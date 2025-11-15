// lib/screens/chat/chat_rooms_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/api_config.dart';
import '../../models/chat_room.dart';
import '../../services/chat_api.dart';
import 'chat_thread_page.dart';

// ⇩ tes widgets communs
import '../../widgets/edu_top_bar.dart';
import '../../widgets/edu_side_drawer.dart';

const kMauve = Color(0xFFA19AD3);

// helper anti-deprecation
Color _a(Color c, double alpha) {
  try {
    // ignore: deprecated_member_use
    return c.withValues(alpha: alpha);
  } catch (_) {
    // ignore: deprecated_member_use
    return c.withOpacity(alpha);
  }
}

// lit unreadCount/unread si dispo, sinon 0
int _safeUnread(ChatRoom r) {
  try {
    final d = r as dynamic;
    final v = d.unreadCount ?? d.unread ?? 0;
    if (v is int) return v;
  } catch (_) {}
  return 0;
}

class ChatRoomsPage extends StatefulWidget {
  const ChatRoomsPage({super.key});
  static const route = '/chat/rooms';

  @override
  State<ChatRoomsPage> createState() => _ChatRoomsPageState();
}

class _ChatRoomsPageState extends State<ChatRoomsPage> {
  final api = ChatApi();
  late Future<List<ChatRoom>> _future;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = api.myRooms();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const EduTopBar(title: 'Messages'),
      drawer: const EduSideDrawer(),
      backgroundColor: const Color(0xFFF6F7FB),
      body: FutureBuilder<List<ChatRoom>>(
        future: _future,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Erreur: ${snap.error}'));
          }

          final rooms = (snap.data ?? [])
              .where((r) {
            if (_query.trim().isEmpty) return true;
            final q = _query.toLowerCase();
            return (r.classeNom ?? '').toLowerCase().contains(q) ||
                (r.niveau ?? '').toLowerCase().contains(q);
          })
              .toList();

          return Column(
            children: [
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _SearchBox(onChanged: (v) => setState(() => _query = v)),
              ),
              const SizedBox(height: 6),

              // Liste compacte: une ligne de séparation entre chaque élément
              Expanded(
                child: rooms.isEmpty
                    ? const Center(child: Text('Aucun salon.'))
                    : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
                  itemCount: rooms.length,
                  separatorBuilder: (_, __) =>
                  const Divider(height: 1, thickness: .6, color: Color(0x1A000000)),
                  itemBuilder: (_, i) {
                    final r = rooms[i];
                    final title = r.classeNom ?? 'Classe ${r.classeId}';
                    final subtitle = [
                      if (r.classeNom != null) r.classeNom!,
                      if (r.niveau != null) 'Niveau ${r.niveau}',
                    ].where((e) => e.isNotEmpty).join(' • ');
                    final unread = _safeUnread(r);

                    return ListTile(
                      contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      dense: true,
                      leading: CircleAvatar(
                        backgroundColor: _a(kMauve, .25),
                        child: Text(
                          title.isNotEmpty ? title[0].toUpperCase() : '#',
                          style: const TextStyle(color: Colors.black87),
                        ),
                      ),
                      title: Text(
                        title,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        subtitle.isEmpty ? ' ' : subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54),
                      ),
                      trailing: unread > 0
                          ? Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: kMauve,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$unread',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                      )
                          : const Icon(Icons.check, size: 18, color: Colors.black38),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatThreadPage(
                              roomId: r.id,
                              roomTitle: r.classeNom ?? 'Classe ${r.classeId}',
                              // SUPPRIMER l'ancien: currentUserId: ApiConfig.currentUserId,
                            ),
                          ),
                        );

                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.onChanged});
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: 'Rechercher (nom, classe, …)',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black12.withOpacity(.05)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black12.withOpacity(.05)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          borderSide: BorderSide(color: kMauve, width: 1),
        ),
      ),
    );
  }
}
