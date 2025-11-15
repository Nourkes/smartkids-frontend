// lib/screens/chat/chat_thread_page.dart
import 'dart:io';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';

import '../../config/api_config.dart';
import '../../models/chat_message.dart';
import '../../services/chat_api.dart';

Color _a(Color c, double alpha) {
  try { return c.withValues(alpha: alpha); } catch (_) { return c.withOpacity(alpha); }
}

const kMauve = Color(0xFFA19AD3);
const kGreen = Color(0xFFA1D6CB); // vert d’eau

class ChatThreadPage extends StatefulWidget {
  final int roomId;
  final String roomTitle;

  /// L’ID de l’utilisateur authentifié.
  /// Passe-le depuis ton écran parent (ou branche ton AuthService ici).
  final int? currentUserId;

  const ChatThreadPage({
    super.key,
    required this.roomId,
    required this.roomTitle,
    this.currentUserId,
  });

  @override
  State<ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<ChatThreadPage> {
  final api = ChatApi();
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  List<ChatMessage> _messages = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _bootstrap() async {
    setState(() => _loading = true);
    try {
      // 👇 récupère l’utilisateur connecté si inconnu
      await api.ensureCurrentUser();
      // charge les messages
      await _load();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
  Future<void> _load({String? before}) async {
    setState(() => _loading = true);
    try {
      final list = await api.messages(widget.roomId, before: before);
      setState(() => _messages = list);
      await Future.delayed(const Duration(milliseconds: 60));
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int? get _currentUserId => widget.currentUserId;

  bool _isMine(ChatMessage m) {
    final meId = ApiConfig.currentUserId;
    if (meId != null && m.userId != null) return m.userId == meId;

    final meName = (ApiConfig.currentUserName ?? '').trim().toLowerCase();
    final other  = (m.userName ?? '').trim().toLowerCase();
    return meName.isNotEmpty && other.isNotEmpty && meName == other;
  }




  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    final sent = await api.sendText(widget.roomId, text);
    setState(() => _messages = [..._messages, sent]);
    await Future.delayed(const Duration(milliseconds: 30));
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  Future<void> _pickImage() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 92);
    if (x == null) return;
    final msg = await api.sendAttachment(widget.roomId, File(x.path), body: x.name);
    setState(() => _messages = [..._messages, msg]);
    await Future.delayed(const Duration(milliseconds: 40));
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  Future<void> _pickAnyFile() async {
    final res = await fp.FilePicker.platform.pickFiles(allowMultiple: false);
    if (res == null || res.files.isEmpty || res.files.first.path == null) return;
    final f = res.files.first;
    final msg = await api.sendAttachment(widget.roomId, File(f.path!), body: f.name);
    setState(() => _messages = [..._messages, msg]);
    await Future.delayed(const Duration(milliseconds: 40));
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  // --- helpers media protégés ---
  Map<String, String>? _authHeadersForMedia() {
    final h = ApiConfig.multipartHeaders;
    return h.isEmpty ? null : h;
  }

  String? _fileUrl(String? storagePath) {
    if (storagePath == null || storagePath.isEmpty) return null;
    return ApiConfig.fileUrl(storagePath);
  }

  Future<void> _downloadToTempAndOpen(String url, {required String suggestedName}) async {
    final r = await http.get(Uri.parse(url), headers: ApiConfig.multipartHeaders)
        .timeout(ApiConfig.timeout);
    if (r.statusCode < 200 || r.statusCode >= 300) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Téléchargement impossible (${r.statusCode})')),
        );
      }
      return;
    }
    final dir = Directory.systemTemp;
    final safeName = suggestedName.isEmpty
        ? 'file_${DateTime.now().millisecondsSinceEpoch}'
        : suggestedName;
    final file = File('${dir.path}/$safeName');
    await file.writeAsBytes(r.bodyBytes);
    await OpenFilex.open(file.path);
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = GoogleFonts.poppins(
      fontWeight: FontWeight.w600, fontSize: 16, color: const Color(0xFF2B2B2B),
    );
    final kb = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: .5,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.white,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.dark,
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            const SizedBox(width: 4),
            CircleAvatar(
              backgroundColor: _a(kMauve, .25),
              child: Text(widget.roomTitle.isNotEmpty ? widget.roomTitle[0] : '#'),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.roomTitle, style: titleStyle),
                Text('en ligne récemment',
                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.black45)),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.call_outlined)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert)),
        ],
      ),

      body: Padding(
        padding: EdgeInsets.only(bottom: kb > 0 ? 6 : 0),
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(child: Text(_error!))
                  : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                itemCount: _messages.length,
                itemBuilder: (_, i) {
                  final m = _messages[i];
                  final mine = _isMine(m);
                  print('MSG id=${m.id}, uid=${m.userId}, me=${ApiConfig.currentUserId} -> mine=$mine');

                  final showDateChip = i == 0 ||
                      m.createdAt.day   != _messages[i - 1].createdAt.day   ||
                      m.createdAt.month != _messages[i - 1].createdAt.month ||
                      m.createdAt.year  != _messages[i - 1].createdAt.year;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showDateChip)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: Colors.black12),
                              ),
                              child: Text(
                                _fmtDate(m.createdAt),
                                style: const TextStyle(fontSize: 11, color: Colors.black54),
                              ),
                            ),
                          ),
                        ),
                      _MessageBubble(
                        message: m,
                        mine: mine,
                        buildUrl: _fileUrl,
                        imageHeaders: _authHeadersForMedia(),
                        onOpenRemoteFile: (url, name) =>
                            _downloadToTempAndOpen(url, suggestedName: name),
                      ),
                    ],
                  );
                },
              ),
            ),
            _InputBar(
              controller: _ctrl,
              onSend: _send,
              onPickImage: _pickImage,
              onPickFile: _pickAnyFile,
            ),
            const SizedBox(height: 4),
            const SafeArea(top: false, child: SizedBox(height: 2)),
          ],
        ),
      ),
    );
  }

  String _fmtDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.buildUrl,
    required this.imageHeaders,
    required this.onOpenRemoteFile,
  });

  final ChatMessage message;
  final bool mine;

  final String? Function(String? storagePath) buildUrl;
  final Map<String, String>? imageHeaders;
  final Future<void> Function(String url, String suggestedName) onOpenRemoteFile;

  @override
  Widget build(BuildContext context) {
    // Couleurs & style : vert d’eau 57% pour "moi", blanc pour "autres"
    final bg       = mine ? _a(kGreen, .57) : Colors.white;
    final border   = mine ? null : Border.all(color: Colors.black12);
    final align    = mine ? Alignment.centerRight : Alignment.centerLeft;

    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(mine ? 18 : 4),
      bottomRight: Radius.circular(mine ? 4 : 18),
    );

    final time = TimeOfDay.fromDateTime(message.createdAt).format(context);

    Widget content;
    if (message.type == 'image') {
      final url = buildUrl(message.attachmentPath);
      content = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 180,
          height: 220,
          child: url == null
              ? const Center(child: Text('Erreur de chargement'))
              : Image.network(
            url,
            headers: imageHeaders,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Center(child: Text('Erreur de chargement')),
            loadingBuilder: (c, child, progress) {
              if (progress == null) return child;
              return const Center(child: CircularProgressIndicator(strokeWidth: 2));
            },
          ),
        ),
      );
    } else if (message.type == 'file') {
      final url = buildUrl(message.attachmentPath);
      content = InkWell(
        onTap: url == null ? null : () => onOpenRemoteFile(url, message.body ?? 'fichier'),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: mine ? _a(kGreen, .57) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: mine ? null : Border.all(color: Colors.black12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.attach_file, size: 18, color: Colors.black54),
              const SizedBox(width: 6),
              Flexible(child: Text(message.body ?? 'Pièce jointe', style: const TextStyle(fontSize: 14))),
            ],
          ),
        ),
      );
    } else {
      content = Text(message.body ?? '', style: const TextStyle(fontSize: 15));
    }

    return Align(
      alignment: align,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(color: bg, borderRadius: radius, border: border),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nom seulement si ce n'est PAS moi
            if (!mine && (message.userName ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(message.userName!, style: const TextStyle(fontSize: 11, color: Colors.black54)),
              ),

            content,

            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(time, style: const TextStyle(fontSize: 10, color: Colors.black45)),
                if (mine) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.done_all, size: 16, color: Colors.black45),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InputBar extends StatefulWidget {
  const _InputBar({
    required this.controller,
    required this.onSend,
    required this.onPickImage,
    required this.onPickFile,
  });
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onPickImage;
  final VoidCallback onPickFile;
  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: widget.controller,
                minLines: 1, maxLines: 6,
                decoration: InputDecoration(
                  hintText: 'Écrire un message…',
                  fillColor: Colors.white, filled: true, isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  prefixIcon: IconButton(
                    tooltip: 'Émojis',
                    icon: const Icon(Icons.emoji_emotions_outlined),
                    onPressed: () {},
                  ),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Image',
                        icon: const Icon(Icons.image_outlined),
                        onPressed: widget.onPickImage,
                      ),
                      IconButton(
                        tooltip: 'Pièce jointe',
                        icon: const Icon(Icons.attach_file),
                        onPressed: widget.onPickFile,
                      ),
                    ],
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: Colors.black12.withOpacity(.05)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: Colors.black12.withOpacity(.05)),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(18)),
                    borderSide: BorderSide(color: kMauve, width: 1),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _SendButton(onTap: widget.onSend),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 44, height: 44,
        decoration: const BoxDecoration(color: kMauve, shape: BoxShape.circle),
        child: const Icon(Icons.send, color: Colors.white),
      ),
    );
  }
}
