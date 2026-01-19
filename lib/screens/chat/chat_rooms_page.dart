// lib/screens/chat/chat_rooms_page.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart';

import '../../config/api_config.dart';
import '../../models/chat_room.dart';
import '../../services/auth_service.dart';
import '../../services/chat_api.dart';
import 'chat_thread_page.dart';

// ⇩ widgets éducateur (on les affiche conditionnellement)
import '../../widgets/edu_top_bar.dart';
import '../../widgets/edu_side_drawer.dart';
import 'package:provider/provider.dart';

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

// ======= JWT role detection (sans modifier ApiConfig) =======

Map<String, dynamic>? _jwtPayload(String token) {
  final parts = token.split('.');
  if (parts.length != 3) return null;

  try {
    final normalized = base64Url.normalize(parts[1]);
    final decoded = utf8.decode(base64Url.decode(normalized));
    final obj = jsonDecode(decoded);

    if (obj is Map<String, dynamic>) return obj;
    if (obj is Map) return Map<String, dynamic>.from(obj);
  } catch (_) {}

  return null;
}

/// Retourne true si le token semble appartenir à un éducateur.
/// (on essaie plusieurs clés possibles: role/type/user_role/isEducator...)
bool _isEducatorFromToken() {
  final t = ApiConfig.token;
  if (t == null || t.isEmpty) return false;

  final p = _jwtPayload(t);
  if (p == null) return false;

  // flags directs
  if (p['isEducator'] == true || p['is_educator'] == true) return true;

  dynamic role = p['role'] ??
      p['type'] ??
      p['user_role'] ??
      p['userRole'] ??
      p['profil'] ??
      p['profile'];

  // parfois rôle dans un objet "user"
  if (role == null && p['user'] is Map) {
    final u = Map<String, dynamic>.from(p['user'] as Map);
    role = u['role'] ?? u['type'] ?? u['user_role'];
  }

  if (role is String) {
    final r = role.toLowerCase();
    // adapte si ton backend met "educateur", "teacher", etc.
    return r.contains('educ') || r.contains('teacher');
  }

  return false;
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
    // ✅ Afficher le chrome éducateur seulement si token éducateur
    final auth = context.watch<AuthService>();
    final showEduChrome = auth.isEducateur;

    return Scaffold(
      appBar: showEduChrome
          ? const EduTopBar(title: 'Messages')
          : AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            final auth = context.read<AuthService>();

            if (auth.isParent) {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/parent/dashboard', // ✅ dashboard parent
                    (route) => false,
              );
            }
            // ⛔ éducateur : aucune action (pas de back, drawer seulement)
          },

        ),


        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,

        title: const Text(
          'Messagerie',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: kMauve, // ✅ lavender
          ),
        ),

        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: Colors.black38,
              size: 24,
            ),
            onPressed: () {
              setState(() {
                _future = api.myRooms(); // ✅ logique EXISTANTE
              });
            },
          ),
        ],
      ),

      drawer: showEduChrome ? const EduSideDrawer() : null,
      backgroundColor: const Color(0xFFFFFFFF),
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

              Expanded(
                child: rooms.isEmpty
                    ? const Center(child: Text('Aucun salon.'))
                    : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
                  itemCount: rooms.length,
                  separatorBuilder: (_, __) => const Divider(
                    height: 1,
                    thickness: .6,
                    color: Color(0x1A000000),
                  ),
                  itemBuilder: (_, i) {
                    final r = rooms[i];
                    final title = r.classeNom ?? 'Classe ${r.classeId}';
                    final subtitle = [
                      if (r.classeNom != null) r.classeNom!,
                      if (r.niveau != null) 'Niveau ${r.niveau}',
                    ].where((e) => e.isNotEmpty).join(' • ');
                    final unread = _safeUnread(r);

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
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
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      trailing: unread > 0
                          ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: kMauve,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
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
        prefixIcon: const Icon(Icons.search, color: Colors.black45),

        filled: true,
        fillColor: Colors.white,

        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: kMauve.withOpacity(0.25), // ✅ léger mauve
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: kMauve.withOpacity(0.18), // ✅ très subtil
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: kMauve, // ✅ focus clair
            width: 1.4,
          ),
        ),
      ),

    );
  }
}
