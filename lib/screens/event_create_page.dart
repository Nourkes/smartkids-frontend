// lib/screens/event_create_page.dart
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/api_service.dart';           // <-- pour getEducateurs + ApiException
import '../services/activites_api.dart';        // <-- NOUVEL import (toutes les méthodes activités)
import '../models/educateur.dart';
import '../models/activite.dart';
import '../config/api_config.dart';
import '../theme/app_colors.dart';
import '../utils/ui_snackbar.dart';

const _violet = Color(0xFFA19AD3);

class EventCreatePage extends StatefulWidget {

  const EventCreatePage({super.key, this.activiteId});
  static const route = '/events/create';
  final int? activiteId;

  @override
  State<EventCreatePage> createState() => _EventCreatePageState();
}

class _EventCreatePageState extends State<EventCreatePage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _startCtrl = TextEditingController();
  final _endCtrl = TextEditingController();

  // Données
  String? _type;
  DateTime? _date;
  TimeOfDay? _start;
  TimeOfDay? _end;
  XFile? _banner;
  String? _bannerUrl;

  // Types
  List<String> _types = [];
  bool _typesLoading = true;
  String? _typesError;

  // Éducateurs
  List<Educateur> _educateurs = [];
  List<int> _selectedEduIds = [];
  bool _edusLoading = true;

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final t = context.read<AuthService>().token;
    if (t != null) ApiConfig.setToken(t);

    _init(); // ⬅️ IMPORTANT
  }


  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _noteCtrl.dispose();
    _dateCtrl.dispose();
    _startCtrl.dispose();
    _endCtrl.dispose();
    super.dispose();
  }

  /* ========================= LOADERS ========================= */
  Future<void> _init() async {
    await _loadTypes();        // ⬅️ 1️⃣ d'abord les types
    await _loadEducateurs();  // ⬅️ 2️⃣ puis éducateurs

    if (widget.activiteId != null) {
      await _loadExisting(widget.activiteId!); // ⬅️ 3️⃣ enfin l’activité
    }
  }

  Future<void> _loadExisting(int id) async {
    try {
      final Activite a = await ActivitesApi.get(id);   // <-- ActivitesApi.get
      setState(() {
        _nameCtrl.text = a.nom;
        _descCtrl.text = a.description ?? '';
        _type = a.type;

        _date  = DateTime.tryParse(a.dateActivite ?? '');
        _start = _parseTime(a.heureDebut ?? a.time);
        _end   = _parseTime(a.heureFin);

        _priceCtrl.text = a.prix ?? '';
        _noteCtrl.text  = a.note ?? '';

        final ids = <int>[];
        if (a.educateurIds != null) {
          ids.addAll(a.educateurIds!);
        } else if (a.educateurs != null) {
          ids.addAll(a.educateurs!.map((e) => e.id).whereType<int>());
        }
        _selectedEduIds = ids;

        _bannerUrl = a.imageUrl;

        _syncDateText();
        _syncTimeTexts();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de charger l’activité: $e')),
      );
    }
  }

  Future<void> _loadTypes() async {
    setState(() {
      _typesLoading = true;
      _typesError = null;
    });

    try {
      final list = await ActivitesApi.types();
      if (!mounted) return;

      setState(() {
        _types = list..sort();
        _typesLoading = false;

        // 🔒 sécurité : garder le type existant
        if (_type != null && !_types.contains(_type)) {
          _types.add(_type!);
          _types.sort();
        }

        // valeur par défaut UNIQUEMENT en création
        if (widget.activiteId == null) {
          _type ??= _types.isNotEmpty ? _types.first : null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _typesLoading = false;
        _typesError = '$e';
      });
    }
  }


  Future<void> _loadEducateurs() async {
    setState(() => _edusLoading = true);
    try {
      final list = await ApiService.getEducateurs();  // <-- reste sur ApiService
      if (!mounted) return;
      setState(() {
        _educateurs = list;
        _edusLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _edusLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de charger les éducateurs: $e')),
      );
    }
  }

  /* ========================= PICKERS ========================= */

  Future<DateTime?> _pickDatePopup(DateTime? initial) async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day);
    final last = DateTime(now.year + 3);

    DateTime init = initial ?? first;
    if (init.isBefore(first)) init = first;
    if (init.isAfter(last)) init = last;

    DateTime temp = init;

    return showDialog<DateTime>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.all(8),
        content: SizedBox(
          width: 300,
          height: 400,
          child: CalendarDatePicker(
            initialDate: init,
            firstDate: first,
            lastDate: last,
            onDateChanged: (d) => temp = d,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, temp), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<TimeOfDay?> _pickTimeWheel(TimeOfDay? initial) async {
    TimeOfDay temp = initial ?? const TimeOfDay(hour: 9, minute: 0);
    return showCupertinoModalPopup<TimeOfDay>(
      context: context,
      builder: (ctx) => Container(
        height: 260,
        color: Colors.white,
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: DateTime(2020, 1, 1, temp.hour, temp.minute),
                use24hFormat: true,
                onDateTimeChanged: (dt) =>
                temp = TimeOfDay(hour: dt.hour, minute: dt.minute),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
                const SizedBox(width: 8),
                CupertinoButton(
                  color: _violet,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  onPressed: () => Navigator.pop(ctx, temp),
                  child: const Text('OK'),
                ),
                const SizedBox(width: 12),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickBanner() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (img == null) return;
    final bytes = await img.length();
    if (bytes > 2 * 1024 * 1024) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image > 2MB. Choisis une image plus légère.')),
      );
      return;
    }
    setState(() {
      _banner = img;
      _bannerUrl = null;
    });
  }

  String _fmtDate(DateTime? d) =>
      d == null ? '' : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  String _fmtTime(TimeOfDay? t) =>
      t == null ? '' : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  void _syncDateText() => _dateCtrl.text = _fmtDate(_date);
  void _syncTimeTexts() {
    _startCtrl.text = _fmtTime(_start);
    _endCtrl.text = _fmtTime(_end);
  }

  TimeOfDay? _parseTime(String? hhmm) {
    if (hhmm == null || hhmm.isEmpty) return null;
    final p = hhmm.split(':');
    final h = int.tryParse(p[0]) ?? 0;
    final m = int.tryParse(p.length > 1 ? p[1] : '0') ?? 0;
    return TimeOfDay(hour: h, minute: m);
  }

  Future<void> _chooseEducateurs() async {
    if (_edusLoading) return;
    if (_educateurs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun éducateur disponible.')),
      );
      return;
    }
    final res = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return FractionallySizedBox(
          heightFactor: 0.6,
          alignment: Alignment.bottomCenter,
          child: _EducateurMultiSheet(
            all: _educateurs,
            initialSelected: _selectedEduIds,
          ),
        );
      },
    );


    if (res != null) setState(() => _selectedEduIds = res);
  }

  /* ========================= SUBMIT ========================= */

  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _submit() async {
    final auth = context.read<AuthService>();
    if (auth.currentUser?.role != 'admin') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seuls les administrateurs peuvent créer et partager des événements.')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;
    if (_date == null || _start == null || _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Merci de renseigner la date et les horaires.')),
      );
      return;
    }
    if (_type == null || _type!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sélectionne un type.')),
      );
      return;
    }
    if (_toMinutes(_end!) <= _toMinutes(_start!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Heure de fin doit être après l’heure de début.')),
      );
      return;
    }

    final payload = {
      'nom': _nameCtrl.text.trim(),
      'description': _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      'type': _type,
      'date_activite': _fmtDate(_date),
      'heure_debut': _fmtTime(_start),
      'heure_fin': _fmtTime(_end),
      'prix': _priceCtrl.text.trim().isEmpty
          ? null
          : double.tryParse(_priceCtrl.text.replaceAll(',', '.')),
      'note': _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      'educateur_ids': _selectedEduIds,
    };

    setState(() => _submitting = true);
    try {
      if (widget.activiteId == null) {
        // ✅ CRÉATION
        await ActivitesApi.create(
          payload,
          image: _banner != null ? File(_banner!.path) : null,
        );
        if (!mounted) return;

        showAppSnackBar(
          context,
          message: 'Activité créée avec succès',
          color: AppColors.mint,
          icon: Icons.check_circle_rounded,
        );
      } else {
        // ✏️ MISE À JOUR
        await ActivitesApi.update(
          widget.activiteId!,
          payload,
          image: _banner != null ? File(_banner!.path) : null,
        );
        if (!mounted) return;

        showAppSnackBar(
          context,
          message: 'Activité mise à jour',
          color: AppColors.lavender,
          icon: Icons.edit_rounded,
        );
      }

      Navigator.of(context).maybePop(true);

    } on ApiException catch (e) {
      if (!mounted) return;

      showAppSnackBar(
        context,
        message: e.toString(),
        color: Colors.redAccent,
        icon: Icons.error_rounded,
      );

    } catch (e) {
      if (!mounted) return;

      showAppSnackBar(
        context,
        message: 'Erreur : $e',
        color: Colors.redAccent,
        icon: Icons.error_outline_rounded,
      );

    } finally {
      if (mounted) setState(() => _submitting = false);
    }

  }

  /* ========================= UI ========================= */

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthService>().currentUser?.role == 'admin';
    final isEdit = widget.activiteId != null;

    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      size: 30,
                      color: AppColors.pink,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),

                  const SizedBox(width: 4),

                  Text(
                    isEdit ? 'Modifier Activité' : 'Ajouter Activité',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                      color: AppColors.pink,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Text(
                isEdit
                    ? 'Mettez à jour les informations de votre activité ci-dessous.'
                    : 'Create your physical event by providing the details below.',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w400, color: Colors.black54),
              ),
              const SizedBox(height: 15),

              if (!isAdmin) const _AdminOnlyNotice(),

              if (isAdmin)
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _FieldShell(
                        child: TextFormField(
                          controller: _nameCtrl,
                          decoration: _input('Event Name'),
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
                        ),
                      ),
                      const SizedBox(height: 15),

                      _FieldShell(
                        child: TextFormField(
                          controller: _descCtrl,
                          maxLines: 5,
                          minLines: 3,
                          decoration: _input('Describe your event'),
                        ),
                      ),
                      const SizedBox(height: 15),

                      // TYPE
                      // TYPE
                      _FieldShell(
                        child: DropdownButtonFormField<String>(
                          value: _type,
                          isExpanded: true,
                          decoration: _input('Type').copyWith(
                            prefixIcon: const Icon(Icons.category_outlined, color: _violet),
                            suffixIcon: _typesLoading
                                ? const Padding(
                              padding: EdgeInsets.only(right: 12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                                : const Icon(Icons.keyboard_arrow_down_rounded),
                            helperText: _typesError,
                            helperStyle: GoogleFonts.poppins(color: Colors.red, fontSize: 12),
                          ),
                          items: _types.map((t) {
                            return DropdownMenuItem(
                              value: t,
                              child: Row(
                                children: [
                                  const Icon(Icons.circle, size: 8, color: _violet),
                                  const SizedBox(width: 10),
                                  Text(
                                    t,
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: _typesLoading ? null : (v) => setState(() => _type = v),
                          validator: (v) => (v == null || v.isEmpty) ? 'Sélectionne un type' : null,
                          dropdownColor: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),



                      const SizedBox(height: 15),

                      // ÉDUCATEURS multi-sélection
                      _FieldShell(
                        child: InkWell(
                          onTap: _chooseEducateurs,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: _input('Supervisors').copyWith(
                              prefixIcon: const Icon(Icons.people_alt_rounded, color: _violet),
                              suffixIcon: _edusLoading
                                  ? const Padding(
                                padding: EdgeInsets.only(right: 12),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                                  : const Icon(Icons.keyboard_arrow_down_rounded),
                            ),
                            child: _selectedEduIds.isEmpty
                                ? Text(
                              'Select supervisors',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: Colors.black38,
                              ),
                            )
                                : Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: _educateurs
                                  .where((e) => _selectedEduIds.contains(e.id))
                                  .map((e) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _violet.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.person_rounded,
                                      size: 16,
                                      color: _violet,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      e.displayName,
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),

                                  ],
                                ),
                              ))
                                  .toList(),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      // DATE
                      _FieldShell(
                        child: InkWell(
                          onTap: () async {
                            final d = await _pickDatePopup(_date);
                            if (d != null) {
                              setState(() {
                                _date = d;
                                _syncDateText();
                              });
                            }
                          },
                          child: IgnorePointer(
                            child: TextFormField(
                              controller: _dateCtrl,
                              decoration: _input('Date activity').copyWith(
                                suffixIcon: const Icon(Icons.calendar_today, size: 20, color: Color(0xFFA19AD3)),
                              ),
                              validator: (v) => (v == null || v.isEmpty) ? 'Choisis une date' : null,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 15),

                      // HEURES
                      Row(
                        children: [
                          Expanded(
                            child: _FieldShell(
                              child: TextFormField(
                                controller: _startCtrl,
                                readOnly: true,
                                onTap: () async {
                                  final t = await _pickTimeWheel(_start);
                                  if (t != null) setState(() {
                                    _start = t;
                                    _syncTimeTexts();
                                  });
                                },
                                decoration: _input('Start time').copyWith(
                                  suffixIcon: IconButton(
                                    icon: const Icon(CupertinoIcons.time),
                                    onPressed: () async {
                                      final t = await _pickTimeWheel(_start);
                                      if (t != null) setState(() {
                                        _start = t;
                                        _syncTimeTexts();
                                      });
                                    },
                                  ),
                                ),
                                validator: (v) => (v == null || v.isEmpty) ? 'Heure requise' : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: _FieldShell(
                              child: TextFormField(
                                controller: _endCtrl,
                                readOnly: true,
                                onTap: () async {
                                  final t = await _pickTimeWheel(_end);
                                  if (t != null) setState(() {
                                    _end = t;
                                    _syncTimeTexts();
                                  });
                                },
                                decoration: _input('End time').copyWith(
                                  suffixIcon: IconButton(
                                    icon: const Icon(CupertinoIcons.time),
                                    onPressed: () async {
                                      final t = await _pickTimeWheel(_end);
                                      if (t != null) setState(() {
                                        _end = t;
                                        _syncTimeTexts();
                                      });
                                    },
                                  ),
                                ),
                                validator: (v) => (v == null || v.isEmpty) ? 'Heure requise' : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),

                      // PRIX (optionnel)
                      _FieldShell(
                        child: TextFormField(
                          controller: _priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: _input('Price (DT)').copyWith(
                            prefixText: 'DT ',
                            prefixStyle: GoogleFonts.poppins(color: Colors.black54),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return null;
                            return double.tryParse(v.replaceAll(',', '.')) == null
                                ? 'Nombre invalide'
                                : null;
                          },
                        ),
                      ),
                      const SizedBox(height: 15),

                      // BANNIÈRE
                      _UploadBanner(
                        file: _banner != null ? File(_banner!.path) : null,
                        imageUrl: _bannerUrl,
                        onPick: _pickBanner,
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Upload a JPEG or PNG. 2:1 looks best. Max 2MB.',
                          style: GoogleFonts.poppins(fontSize: 11, color: Colors.black45, height: 1.25),
                        ),
                      ),
                      const SizedBox(height: 15),

                      // NOTE (optionnel)
                      _FieldShell(
                        child: TextFormField(
                          controller: _noteCtrl,
                          maxLines: 3,
                          decoration: _input('Note (optional)'),
                        ),
                      ),
                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _violet,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: _submitting
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(isEdit ? 'Mettre à jour' : 'Partager',
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _input(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.poppins(fontSize: 14, color: Colors.black38),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
  );
}

/* ========================= Sub-widgets ========================= */
// ... (le reste de tes sous-widgets inchangé)


/* ========================= Sub-widgets ========================= */

class _FieldShell extends StatelessWidget {
  final Widget child;
  const _FieldShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x0D000000), blurRadius: 10, offset: Offset(0, 4))
        ],
      ),
      child: child,
    );
  }
}

class _UploadBanner extends StatelessWidget {
  final File? file;
  final String? imageUrl; // pour l’édition
  final VoidCallback onPick;
  const _UploadBanner({required this.file, required this.onPick, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final hasLocal = file != null;
    final hasRemote = !hasLocal && imageUrl != null && imageUrl!.isNotEmpty;

    return AspectRatio(
      aspectRatio: 2 / 1,
      child: InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.pageBg, // ✅ background blanc
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: hasLocal
                ? ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                file!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              ),
            )
                : hasRemote
                ? ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, __, ___) => _empty(),
              ),
            )
                : _empty(),
          ),
        ),
      ),
    );
  }

  Widget _empty() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
      boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8)],
    ),
    child: Text('Upload event banner', style: GoogleFonts.poppins(color: Colors.black54)),
  );
}

/// Bottom sheet de multi-sélection avec recherche
class _EducateurMultiSheet extends StatefulWidget {
  final List<Educateur> all;
  final List<int> initialSelected;
  const _EducateurMultiSheet({required this.all, required this.initialSelected});

  @override
  State<_EducateurMultiSheet> createState() => _EducateurMultiSheetState();
}

class _EducateurMultiSheetState extends State<_EducateurMultiSheet> {
  final _search = TextEditingController();
  late List<Educateur> _filtered;
  late Set<int> _selected;

  @override
  void initState() {
    super.initState();
    _filtered = [...widget.all];
    _selected = widget.initialSelected.toSet();
    _search.addListener(_applyFilter);
  }

  void _applyFilter() {
    final q = _search.text.toLowerCase().trim();
    setState(() {
      _filtered = q.isEmpty
          ? [...widget.all]
          : widget.all.where((e) {
        final name = '${e.prenom ?? ''} ${e.nom ?? ''}'.toLowerCase();
        return name.contains(q);
      }).toList();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.pageBg, // ✅ BLANC
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ⬇️ le reste de TON code inchangé

                const SizedBox(height: 8),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Rechercher un éducateur',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: const Color(0xFFF3F3F6),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _filtered.length,
                itemBuilder: (_, i) {
                  final e = _filtered[i];
                  final selected = _selected.contains(e.id);

                  final name = e.displayName;
                  final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';

                  return InkWell(
                    onTap: () {
                      setState(() {
                        selected ? _selected.remove(e.id) : _selected.add(e.id);
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.shadow,
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // 🟢 CERCLE + LETTRE (mint)
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.mint.withOpacity(0.18),
                            child: Text(
                              letter,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.mint,
                              ),
                            ),
                          ),

                          const SizedBox(width: 14),

                          // 👤 NOM
                          Expanded(
                            child: Text(
                              name,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                          ),

                          // ✅ CHECK MINT
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected ? AppColors.mint : Colors.transparent,
                              border: Border.all(
                                color: selected ? AppColors.mint : Colors.black26,
                                width: 1.5,
                              ),
                            ),
                            child: selected
                                ? const Icon(
                              Icons.check,
                              size: 14,
                              color: Colors.white,
                            )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Row(
                children: [
                  // ❌ ANNULER (pink)
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.pink,
                      textStyle: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Annuler'),
                  ),

                  const Spacer(),

                  // ✅ VALIDER (mint)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.mint,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      textStyle: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () => Navigator.pop(context, _selected.toList()),
                    child: const Text('Valider'),
                  ),
                ],
              ),
            ),

          ],
            ),
        ),
      ),
    );
  }
}

class _AdminOnlyNotice extends StatelessWidget {
  const _AdminOnlyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFE0B2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock, color: Colors.orange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Seuls les administrateurs peuvent créer et partager des événements.',
              style: GoogleFonts.poppins(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
