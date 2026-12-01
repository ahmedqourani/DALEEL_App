import 'package:cloud_firestore/cloud_firestore.dart';

class Chat {
  final String id;
  final String requestId;
  final List<String> participantIds;

  final Map<String, String> participantNames;

  final String lastMessage;
  final DateTime lastMessageAt;
  final String lastSenderId;
  final Map<String, DateTime> readAt;

  String? peerIdFor(String viewerUid) => viewerUid.isEmpty
      ? null
      : participantIds
            .where((id) => id.isNotEmpty && id != viewerUid)
            .firstOrNull;

  String peerSavedNameFor(String viewerUid) =>
      participantNames[peerIdFor(viewerUid)]?.trim() ?? '';

  bool isUnreadFor(String uid) =>
      uid.isNotEmpty &&
      lastMessage.isNotEmpty &&
      lastSenderId.isNotEmpty &&
      lastSenderId != uid &&
      (readAt[uid] == null || lastMessageAt.isAfter(readAt[uid]!));

  const Chat({
    required this.id,
    required this.requestId,
    required this.participantIds,
    required this.participantNames,
    required this.lastMessage,
    required this.lastMessageAt,
    this.lastSenderId = '',
    this.readAt = const {},
  });

  factory Chat.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Chat(
      id: doc.id,
      requestId: d['requestId'] ?? '',
      participantIds: List<String>.from(d['participantIds'] ?? []),
      participantNames: Map<String, String>.from(d['participantNames'] ?? {}),
      lastMessage: d['lastMessage'] ?? '',
      lastSenderId: d['lastSenderId'] as String? ?? '',
      readAt: {
        for (final e in (d['readAt'] as Map<String, dynamic>? ?? {}).entries)
          if (e.value is Timestamp) e.key: (e.value as Timestamp).toDate(),
      },
      lastMessageAt:
          (d['lastMessageAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'requestId': requestId,
    'participantIds': participantIds,
    'participantNames': participantNames,
    'lastMessage': lastMessage,
    'lastMessageAt': Timestamp.fromDate(lastMessageAt),
  };
}

class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
  });

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return ChatMessage(
      id: doc.id,
      senderId: d['senderId'] ?? '',
      text: d['text'] ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
