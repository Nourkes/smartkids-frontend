// lib/models/chat_message.dart
import '../config/api_config.dart';

class ChatMessage {
  final int id;
  final int roomId;
  final int? userId;
  final String? userName;
  final String? body;
  /// 'text' | 'image' | 'file'
  final String type;
  /// Chemin de stockage Laravel, ex: "chat_attachments/abc.jpg"
  final String? attachmentPath;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.userName,
    required this.body,
    required this.type,
    required this.attachmentPath,
    required this.createdAt,
  });

  /// URL publique de l’attachement si présent (dépend de `php artisan storage:link`)
  String? get fileUrl =>
      attachmentPath == null ? null : ApiConfig.fileUrl(attachmentPath!);

  factory ChatMessage.fromJson(Map<String, dynamic> j) {
    final user = j['user'] as Map<String, dynamic>?;

    int? uid;
    if (j['user_id'] != null) {
      uid = (j['user_id'] is num)
          ? (j['user_id'] as num).toInt()
          : int.tryParse(j['user_id'].toString());
    } else if (user?['id'] != null) {
      uid = (user!['id'] is num)
          ? (user['id'] as num).toInt()
          : int.tryParse(user['id'].toString());
    }

    String? name = j['user_name']?.toString() ?? user?['name']?.toString();

    return ChatMessage(
      id: (j['id'] as num).toInt(),
      roomId: (j['room_id'] as num).toInt(),
      userId: uid,
      userName: name,
      body: j['body']?.toString(),
      type: (j['type']?.toString() ?? 'text'),
      attachmentPath: j['attachment_path']?.toString(),
      createdAt: DateTime.parse(j['created_at'].toString()),
    );
  }


  Map<String, dynamic> toJson() => {
    'id': id,
    'room_id': roomId,
    'user_id': userId,
    'user_name': userName,
    'body': body,
    'type': type,
    'attachment_path': attachmentPath,
    'created_at': createdAt.toIso8601String(),
  };
}
