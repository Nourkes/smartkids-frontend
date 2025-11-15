// lib/screens/participer_sheet.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/activite.dart';
import '../services/parent_activites_api.dart';
import '../services/api_service.dart'; // ApiException

// ✅ chemins corrects depuis lib/screens/
import 'parent/parent_child_picker_page.dart';
import '../state/selected_child_store.dart';

class ParticiperSheet extends StatefulWidget {
  final Activite activite;
  const ParticiperSheet({super.key, required this.activite});

  @override
  State<ParticiperSheet> createState() => _ParticiperSheetState();
}

class _ParticiperSheetState extends State<ParticiperSheet> {
  String? _remarques;
  String? _methode; // cash | carte | en_ligne
  bool _submitting = false;

  bool get _payant =>
      (widget.activite.prix != null && widget.activite.prix!.trim().isNotEmpty);

  Future<void> _pickChild() async {
    await Navigator.of(context).pushNamed(ParentChildPickerPage.route);
    if (mounted) setState(() {}); // rafraîchir l’affichage
  }

  Future<void> _submit() async {
    final selected = context.read<SelectedChildStore>().current; // ✅ getter
    if (selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choisissez d’abord un enfant.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await ParentActivitesApi.participer(
        activiteId: widget.activite.id,
        enfantId: selected.id,                 // ✅ id
        remarques: _remarques,
        methodePaiement: _payant ? (_methode ?? 'cash') : null,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = context.watch<SelectedChildStore>().current; // ✅

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          top: 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Participer à "${widget.activite.nom}"',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),

            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  if (selected != null)
                    Chip(
                      label: Text(selected.label),
                      onDeleted: () =>
                          context.read<SelectedChildStore>().set(null),
                    ),
                  TextButton.icon(
                    onPressed: _pickChild,
                    icon: const Icon(Icons.switch_account),
                    label: Text(
                      selected == null ? 'Choisir un enfant' : 'Changer',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            TextField(
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Remarques (optionnel)',
              ),
              minLines: 2,
              maxLines: 3,
              onChanged: (v) => _remarques = v,
            ),

            if (_payant) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _methode,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Méthode de paiement',
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'cash', child: Text('Espèces / à l’école')),
                  DropdownMenuItem(
                      value: 'carte', child: Text('Carte (en ligne)')),
                  DropdownMenuItem(
                      value: 'en_ligne', child: Text('Autre en ligne')),
                ],
                onChanged: (v) => setState(() => _methode = v),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Prix : ${widget.activite.prix}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],

            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text('Confirmer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
