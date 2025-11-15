// lib/models/chat_room.dart
class ChatRoom {
  final int id;
  final int classeId;
  final String? classeNom;
  final String? niveau;
  final int messagesCount;
  ChatRoom({required this.id, required this.classeId, this.classeNom, this.niveau, required this.messagesCount});
  factory ChatRoom.fromJson(Map<String,dynamic> j) => ChatRoom(
    id: j['id'] as int,
    classeId: (j['classe']?['id'] ?? j['classe_id']) as int,
    classeNom: j['classe']?['nom']?.toString(),
    niveau: j['classe']?['niveau']?.toString(),
    messagesCount: (j['messages_count'] as num?)?.toInt() ?? 0,
  );
}
