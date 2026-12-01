import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;
  final String targetUserId;
  final String authorId;
  final String authorName;
  final int rating;
  final String comment;
  final String requestId;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.targetUserId,
    required this.authorId,
    required this.authorName,
    required this.rating,
    required this.comment,
    required this.requestId,
    required this.createdAt,
  });

  factory Review.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Review(
      id: doc.id,
      targetUserId: d['targetUserId'] ?? '',
      authorId: d['authorId'] ?? '',
      authorName: d['authorName'] ?? '',
      rating: d['rating'] ?? 0,
      comment: d['comment'] ?? '',
      requestId: d['requestId'] ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'targetUserId': targetUserId,
    'authorId': authorId,
    'authorName': authorName,
    'rating': rating,
    'comment': comment,
    'requestId': requestId,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

class AppNotification {
  final String id;
  final String title;
  final String body;

  final String type;

  final String relatedId;
  final bool read;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.relatedId,
    required this.read,
    required this.createdAt,
  });

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AppNotification(
      id: doc.id,
      title: d['title'] ?? '',
      body: d['body'] ?? '',
      type: d['type'] ?? '',
      relatedId: d['relatedId'] ?? '',
      read: d['read'] ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
