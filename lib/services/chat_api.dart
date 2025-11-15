// lib/services/chat_api.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/chat_room.dart';
import '../models/chat_message.dart';

class ChatApi {
  final http.Client _http;
  ChatApi({http.Client? client}) : _http = client ?? http.Client();

  Uri _u(String p, [Map<String, String>? q]) {
    final base = Uri.parse(ApiConfig.baseUrl);
    final path = base.path.endsWith('/api') ? '${base.path}$p' : '${base.path}/api$p';
    final u = base.replace(path: path);
    return q == null ? u : u.replace(queryParameters: q);
  }

  Map<String, String> get _h => ApiConfig.headers;

  dynamic _json(http.Response r) {
    final s = utf8.decode(r.bodyBytes);
    return s.isEmpty ? null : jsonDecode(s);
  }

  Never _fail(http.Response r) {
    final d = _json(r);
    final msg = d is Map ? (d['message']?.toString() ?? 'Erreur API') : 'Erreur API';
    throw Exception('HTTP ${r.statusCode} ${r.request?.url.path} — $msg');
  }

  // -------- Rooms --------
  Future<List<ChatRoom>> myRooms() async {
    final r = await _http.get(_u('/chat/rooms'), headers: _h);
    if (r.statusCode != 200) _fail(r);
    final list = (_json(r)['data'] as List?) ?? const [];
    return list.map((e) => ChatRoom.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<int> ensureRoomForClasse(int classeId) async {
    final r = await _http.get(_u('/chat/rooms/by-classe/$classeId'), headers: _h);
    if (r.statusCode != 200) _fail(r);
    return (_json(r)['data']['room_id'] as num).toInt();
  }

  // -------- Messages --------
  Future<List<ChatMessage>> messages(int roomId, {String? before, int limit = 30}) async {
    final q = {'limit': '$limit', if (before != null) 'before': before};
    final r = await _http.get(_u('/chat/rooms/$roomId/messages', q), headers: _h);
    if (r.statusCode != 200) _fail(r);
    final list = (_json(r)['data'] as List?) ?? const [];
    return list.map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<ChatMessage> sendText(int roomId, String text) async {
    final r = await _http.post(
      _u('/chat/rooms/$roomId/messages'),
      headers: {..._h, 'Content-Type': 'application/json'},
      body: jsonEncode({'body': text, 'type': 'text'}),
    );
    if (r.statusCode < 200 || r.statusCode >= 300) _fail(r);
    final d = _json(r)['data'] as Map;
    return ChatMessage.fromJson(Map<String, dynamic>.from(d));
  }

  /// Envoi multipart (champ backend: 'attachment')
  Future<ChatMessage> sendAttachment(int roomId, File file, {String? body}) async {
    final req = http.MultipartRequest('POST', _u('/chat/rooms/$roomId/messages'));

    // Propager les headers utiles (ex: Authorization). Ne pas écraser Content-Type.
    ApiConfig.headers.forEach((k, v) {
      if (k.toLowerCase() != 'content-type') req.headers[k] = v;
    });

    if (body != null && body.isNotEmpty) req.fields['body'] = body;

    req.files.add(await http.MultipartFile.fromPath('attachment', file.path));

    final streamed = await req.send();
    final resp = await http.Response.fromStream(streamed);
    if (resp.statusCode < 200 || resp.statusCode >= 300) _fail(resp);

    final d = (_json(resp)['data']) as Map;
    return ChatMessage.fromJson(Map<String, dynamic>.from(d));
  }
  Future<void> ensureCurrentUser() async {
    if (ApiConfig.currentUserId != null) return;

    // Essaie /me puis /user (adapte si ton backend expose un autre chemin)
    final candidates = <String>['/me', '/user', '/auth/me'];
    Exception? lastErr;

    for (final p in candidates) {
      try {
        final r = await _http.get(_u(p), headers: _h);
        if (r.statusCode >= 200 && r.statusCode < 300) {
          final d = _json(r);
          // on accepte plusieurs formes: {id,name}, {data:{id,name}}, {user:{id,name}}
          Map u;
          if (d is Map && d['data'] is Map) {
            u = Map.from(d['data']);
          } else if (d is Map && d['user'] is Map) {
            u = Map.from(d['user']);
          } else if (d is Map) {
            u = d;
          } else {
            throw Exception('Réponse inconnue pour $p');
          }

          final idRaw = u['id'];
          final nameRaw = (u['name'] ?? u['fullname'] ?? u['username'])?.toString();

          final id = (idRaw is num) ? idRaw.toInt() : int.tryParse(idRaw?.toString() ?? '');
          if (id == null) throw Exception('id utilisateur manquant pour $p');

          ApiConfig.setCurrentUser(id: id, name: nameRaw);
          return; // succès
        } else {
          lastErr = Exception('HTTP ${r.statusCode} ${r.request?.url.path}');
        }
      } catch (e) {
        lastErr = Exception('Erreur $p: $e');
      }
    }
    if (lastErr != null) throw lastErr;
  }
  Future<void> markRead(int roomId) async {
    final r = await _http.post(_u('/chat/rooms/$roomId/read'), headers: _h);
    if (r.statusCode != 200) _fail(r);
  }
}
