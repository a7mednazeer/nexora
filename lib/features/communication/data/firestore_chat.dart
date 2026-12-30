import 'package:cloud_firestore/cloud_firestore.dart';

import '../../authentication/domain/auth_repository.dart';
import '../domain/chat.dart';

class FirestoreChat implements ChatRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  @override
  Stream<List<Conversation>> conversations(String userId) => _db
      .collection('conversations')
      .where('members', arrayContains: userId)
      .snapshots()
      .map((snap) {
        final list = [
          for (final doc in snap.docs)
            Conversation(
              id: doc.id,
              emails: Map<String, String>.from(doc.data()['emails'] as Map),
              lastMessage: doc.data()['lastMessage'] as String? ?? '',
              name: doc.data()['name'] as String? ?? '',
              updatedAt:
                  (doc.data()['updatedAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
            ),
        ];
        return list..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      });

  @override
  Future<String?> start(AppUser me, String email) async {
    final address = email.trim().toLowerCase();
    if (address.isEmpty || address.contains('/')) return null;
    final found = await _db.collection('userLookup').doc(address).get();
    final other = found.data()?['uid'] as String?;
    if (other == null || other == me.id) return null;
    final members = [me.id, other]..sort();
    final id = members.join('_');
    // Merge creates the chat, or only bumps updatedAt if it already exists.
    await _db.collection('conversations').doc(id).set({
      'members': members,
      'emails': {me.id: me.email.toLowerCase(), other: address},
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return id;
  }

  @override
  Future<String?> createGroup(
    AppUser me,
    String name,
    List<String> emails,
  ) async {
    final people = {me.id: me.email.toLowerCase()};
    for (final raw in emails) {
      final address = raw.trim().toLowerCase();
      if (address.isEmpty) continue;
      if (address.contains('/')) return null;
      final found = await _db.collection('userLookup').doc(address).get();
      final uid = found.data()?['uid'] as String?;
      if (uid == null) return null;
      people[uid] = address;
    }
    if (people.length < 3 || people.length > 8) return null;
    final doc = _db.collection('conversations').doc();
    await doc.set({
      'name': name,
      'members': people.keys.toList(),
      'emails': people,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  @override
  Stream<List<Message>> messages(String conversationId) => _db
      .collection('conversations/$conversationId/messages')
      .orderBy('sentAt', descending: true)
      .limit(100)
      .snapshots()
      .map(
        (snap) => [
          for (final doc in snap.docs)
            Message(
              id: doc.id,
              senderId: doc.data()['senderId'] as String,
              text: doc.data()['text'] as String,
            ),
        ],
      );

  @override
  Future<void> send(String conversationId, String senderId, String text) async {
    final chat = _db.collection('conversations').doc(conversationId);
    final batch = _db.batch()
      ..set(chat.collection('messages').doc(), {
        'senderId': senderId,
        'text': text,
        'sentAt': FieldValue.serverTimestamp(),
      })
      ..update(chat, {
        'lastMessage': text,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    await batch.commit();
  }
}
