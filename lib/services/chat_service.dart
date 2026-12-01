import 'session_streams.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('chats');

  Stream<List<Chat>> watchMine(String uid) {
    if (uid.isEmpty) return SessionStreams.value(const []);
    return SessionStreams.instance
        .bind(
          () => _col.where('participantIds', arrayContains: uid).snapshots(),
          ownerUid: uid,
        )
        .map((s) {
          final chats = s.docs.map(Chat.fromDoc).toList();
          // Sorted on the client to avoid a composite index.
          chats.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
          return chats;
        });
  }

  Stream<List<ChatMessage>> watchMessages(String chatId) {
    if (chatId.isEmpty) return SessionStreams.value(const []);
    return SessionStreams.instance
        .bind(
          () => _col
              .doc(chatId)
              .collection('messages')
              .orderBy('createdAt')
              .snapshots(),
        )
        .map((s) => s.docs.map(ChatMessage.fromDoc).toList());
  }

  // Chat id is the request id, so rules can allow a single doc read.
  Future<Chat?> findByRequest(String requestId) async {
    try {
      final doc = await _col.doc(requestId).get();
      if (!doc.exists) return null;
      return Chat.fromDoc(doc);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  Future<Chat> getOrCreateChat({
    required String requestId,
    required String ownerId,
    required String ownerName,
    required String requesterId,
    required String requesterName,
  }) async {
    final existing = await findByRequest(requestId);
    if (existing != null) return existing;
    await createChat(
      requestId: requestId,
      ownerId: ownerId,
      ownerName: ownerName,
      requesterId: requesterId,
      requesterName: requesterName,
    );
    final created = await findByRequest(requestId);
    if (created == null) {
      throw StateError('Chat could not be created or loaded');
    }
    return created;
  }

  Future<Chat> getOrCreateDirectChat({
    required String myId,
    required String myName,
    required String otherId,
    required String otherName,
  }) async {
    final pair = [myId, otherId]..sort();
    final id = 'direct_${pair[0]}_${pair[1]}';
    final doc = _col.doc(id);
    await _createIfMissing(
      doc,
      Chat(
        id: id,
        requestId: '',
        participantIds: [myId, otherId],
        participantNames: {myId: myName, otherId: otherName},
        lastMessage: '',
        lastMessageAt: DateTime.now(),
      ),
    );
    return Chat.fromDoc(await doc.get());
  }

  Future<String> createChat({
    required String requestId,
    required String ownerId,
    required String ownerName,
    required String requesterId,
    required String requesterName,
  }) async {
    final doc = _col.doc(requestId);
    await _createIfMissing(
      doc,
      Chat(
        id: doc.id,
        requestId: requestId,
        participantIds: [ownerId, requesterId],
        participantNames: {ownerId: ownerName, requesterId: requesterName},
        lastMessage: '',
        lastMessageAt: DateTime.now(),
      ),
    );
    return doc.id;
  }

  Future<void> _createIfMissing(
    DocumentReference<Map<String, dynamic>> doc,
    Chat chat,
  ) async {
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(doc);
      if (!snapshot.exists) transaction.set(doc, chat.toMap());
    });
  }

  Future<void> markRead(String chatId, String uid, DateTime seenAt) async {
    if (chatId.isEmpty || uid.isEmpty) return;
    await _col.doc(chatId).update({'readAt.$uid': Timestamp.fromDate(seenAt)});
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final batch = _db.batch();
    batch.set(_col.doc(chatId).collection('messages').doc(), {
      'senderId': senderId,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(_col.doc(chatId), {
      'lastMessage': trimmed,
      'lastSenderId': senderId,
      'lastMessageAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
