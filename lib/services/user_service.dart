import 'package:firebase_auth/firebase_auth.dart';
import 'session_streams.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/review.dart';

class UserService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<int> watchCompletedSwapCount(String uid) {
    if (uid.isEmpty) return SessionStreams.value(0);
    return SessionStreams.instance
        .bind(
          () => _db
              .collection('users')
              .doc(uid)
              .collection('completed_swaps')
              .snapshots(),
        )
        .map((s) => s.docs.length);
  }

  Future<void> repairCompletedSwapCounts(String uid) async {
    if (uid.isEmpty || FirebaseAuth.instance.currentUser?.uid != uid) return;
    for (final field in ['ownerId', 'requesterId']) {
      final docs = await _db
          .collection('swap_requests')
          .where(field, isEqualTo: uid)
          .get();
      for (final d in docs.docs.where(
        (d) => d.data()['status'] == 'completed',
      )) {
        final batch = _db.batch();
        for (final person in [d.data()['ownerId'], d.data()['requesterId']]) {
          batch.set(
            _db
                .collection('users')
                .doc(person as String)
                .collection('completed_swaps')
                .doc(d.id),
            {'completed': true},
          );
        }
        await batch.commit();
      }
    }
  }

  Stream<AppUser?> watchUser(String uid) {
    if (uid.isEmpty) return SessionStreams.value(null);
    return SessionStreams.instance
        .bind(() => _db.collection('users').doc(uid).snapshots())
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }

  Future<void> updateProfile(String uid, Map<String, dynamic> fields) =>
      _db.collection('users').doc(uid).update(fields);

  Stream<Set<String>> watchFavoriteIds(String uid) {
    if (uid.isEmpty) return SessionStreams.value(const <String>{});
    return SessionStreams.instance
        .bind(
          () => _db
              .collection('users')
              .doc(uid)
              .collection('favorites')
              .snapshots(),
          ownerUid: uid,
        )
        .map((s) => s.docs.map((d) => d.id).toSet());
  }

  Future<void> toggleFavorite(String uid, String listingId, bool isFav) {
    final doc = _db
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .doc(listingId);
    return isFav
        ? doc.delete()
        : doc.set({'addedAt': FieldValue.serverTimestamp()});
  }

  Stream<List<Review>> watchReviewsFor(String uid) {
    if (uid.isEmpty) return SessionStreams.value(const []);
    return SessionStreams.instance
        .bind(
          () => _db
              .collection('reviews')
              .where('targetUserId', isEqualTo: uid)
              .snapshots(),
        )
        .map((s) {
          final reviews = s.docs.map(Review.fromDoc).toList();
          // Sorted on the client to avoid a composite index.
          reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return reviews;
        });
  }

  Future<void> addReview(Review review) async {
    if (review.authorId.isEmpty ||
        review.requestId.isEmpty ||
        review.rating < 1 ||
        review.rating > 5) {
      throw ArgumentError('Invalid review');
    }
    final reviewId = '${review.requestId}_${review.authorId}';
    final reviewDoc = _db.collection('reviews').doc(reviewId);
    final requestDoc = _db.collection('swap_requests').doc(review.requestId);
    await _db
        .runTransaction((transaction) async {
          final swapSnap = await transaction.get(requestDoc);
          final existing = await transaction.get(reviewDoc);
          final swap = swapSnap.data();
          if (swap == null || swap['status'] != 'completed') {
            throw StateError('The swap is not completed');
          }
          final isOwner = swap['ownerId'] == review.authorId;
          if (!isOwner && swap['requesterId'] != review.authorId) {
            throw StateError('Reviewer is not a participant');
          }
          final targetId =
              (isOwner ? swap['requesterId'] : swap['ownerId']) as String;
          if (review.targetUserId != targetId) {
            throw StateError('Wrong review target');
          }
          final flag = isOwner ? 'ownerRated' : 'requesterRated';
          if (existing.exists || swap[flag] == true) return;
          final userDoc = _db.collection('users').doc(targetId);
          final userSnap = await transaction.get(userDoc);
          final data = userSnap.data();
          if (data == null) throw StateError('Target profile is missing');
          final oldCount = (data['ratingCount'] as num?)?.toInt() ?? 0;
          final oldAverage = (data['ratingAvg'] as num?)?.toDouble() ?? 0.0;
          transaction.set(reviewDoc, {
            ...review.toMap(),
            'createdAt': FieldValue.serverTimestamp(),
          });
          transaction.update(userDoc, {
            'ratingCount': oldCount + 1,
            'ratingAvg':
                (oldAverage * oldCount + review.rating) / (oldCount + 1),
            'lastReviewId': reviewId,
          });
          transaction.update(requestDoc, {flag: true});
        })
        .timeout(const Duration(seconds: 25));
  }

  Stream<List<AppNotification>> watchNotifications(String uid) {
    if (uid.isEmpty) return SessionStreams.value(const []);
    return SessionStreams.instance
        .bind(
          () => _db
              .collection('users')
              .doc(uid)
              .collection('notifications')
              .orderBy('createdAt', descending: true)
              .limit(50)
              .snapshots(),
          ownerUid: uid,
        )
        .map((s) => s.docs.map(AppNotification.fromDoc).toList());
  }

  Future<void> markNotificationRead(String uid, String id) => _db
      .collection('users')
      .doc(uid)
      .collection('notifications')
      .doc(id)
      .update({'read': true});

  Future<void> saveFcmToken(String uid, String token) async {
    if (uid.isEmpty || FirebaseAuth.instance.currentUser?.uid != uid) return;
    try {
      await _db.collection('users').doc(uid).update({
        'fcmTokens': FieldValue.arrayUnion([token]),
      });
    } on FirebaseException {
      if (FirebaseAuth.instance.currentUser?.uid == uid) rethrow;
    }
  }
}
