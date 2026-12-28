import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../authentication/domain/auth_repository.dart';

class Conversation {
  const Conversation(
      {required this.id,
      required this.emails,
      this.lastMessage = '',
      required this.updatedAt});
  final String id;
  final Map<String, String> emails;
  final String lastMessage;
  final DateTime updatedAt;

  String otherEmail(String me) {
    for (final e in emails.entries) {
      if (e.key != me) return e.value;
    }
    return '';
  }
}

class Message {
  const Message(
      {required this.id, required this.senderId, required this.text});
  final String id;
  final String senderId;
  final String text;
}

abstract interface class ChatRepository {
  Stream<List<Conversation>> conversations(String userId);

  /// Returns the conversation id, or null if no user has that email.
  Future<String?> start(AppUser me, String email);

  /// Newest first.
  Stream<List<Message>> messages(String conversationId);
  Future<void> send(String conversationId, String senderId, String text);
}

final chatProvider =
    Provider<ChatRepository>((ref) => throw UnimplementedError());
