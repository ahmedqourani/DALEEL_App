import 'session_streams.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_strings.dart';
import '../models/swap_request.dart';

class RequestService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('swap_requests');

  // Equality filters only, so no composite index is needed. Sorted on the client.
  static List<SwapRequest> _newestFirst(List<SwapRequest> items) {
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Stream<List<SwapRequest>> watchIncoming(String uid) {
    if (uid.isEmpty) return SessionStreams.value(const []);
    return SessionStreams.instance
        .bind(
          () => _col.where('ownerId', isEqualTo: uid).snapshots(),
          ownerUid: uid,
        )
        .map((s) => _newestFirst(s.docs.map(SwapRequest.fromDoc).toList()));
  }

  Stream<List<SwapRequest>> watchOutgoing(String uid) {
    if (uid.isEmpty) return SessionStreams.value(const []);
    return SessionStreams.instance
        .bind(
          () => _col.where('requesterId', isEqualTo: uid).snapshots(),
          ownerUid: uid,
        )
        .map((s) => _newestFirst(s.docs.map(SwapRequest.fromDoc).toList()));
  }

  Stream<SwapRequest?> watchOne(String id) {
    if (id.isEmpty) return SessionStreams.value(null);
    return SessionStreams.instance
        .bind(() => _col.doc(id).snapshots())
        .map((doc) => doc.exists ? SwapRequest.fromDoc(doc) : null);
  }

  Future<String> sendRequest(SwapRequest request) async {
    final doc = _col.doc();
    final batch = _db.batch();
    batch.set(
      doc,
      SwapRequest(
        id: doc.id,
        listingId: request.listingId,
        listingTitle: request.listingTitle,
        listingImage: request.listingImage,
        ownerId: request.ownerId,
        ownerName: request.ownerName,
        requesterId: request.requesterId,
        requesterName: request.requesterName,
        offeredListingId: request.offeredListingId,
        offeredTitle: request.offeredTitle,
        offeredImage: request.offeredImage,
        message: request.message,
        status: SwapStatus.pending,
        createdAt: DateTime.now(),
      ).toMap(),
    );

    _notify(
      batch: batch,
      uid: request.ownerId,
      title: AppStrings.notifNewRequestTitle,
      body:
          '${request.requesterName} عايز يبدل معاك في "${request.listingTitle}".',
      type: 'request',
      relatedId: doc.id,
    );
    await batch.commit();
    return doc.id;
  }

  Future<void> accept(SwapRequest r) async {
    final batch = _db.batch();
    batch.update(_col.doc(r.id), {'status': 'accepted'});
    _notify(
      batch: batch,
      uid: r.requesterId,
      title: AppStrings.notifAcceptedTitle,
      body:
          '${r.ownerName} قبل طلب التبديل في "${r.listingTitle}". افتح الشات واتفقوا على التبديل!',
      type: 'request',
      relatedId: r.id,
    );
    await batch.commit();
  }

  Future<void> decline(SwapRequest r) async {
    final batch = _db.batch();
    batch.update(_col.doc(r.id), {'status': 'declined'});
    _notify(
      batch: batch,
      uid: r.requesterId,
      title: AppStrings.notifDeclinedTitle,
      body: '${r.ownerName} رفض طلب التبديل في "${r.listingTitle}".',
      type: 'request',
      relatedId: r.id,
    );
    await batch.commit();
  }

  Future<void> cancel(String id) =>
      _col.doc(id).update({'status': 'cancelled'});

  Future<void> complete(SwapRequest r) async {
    await _db
        .runTransaction((transaction) async {
          final requestDoc = _col.doc(r.id);
          final snapshot = await transaction.get(requestDoc);
          if (!snapshot.exists) throw StateError('Request no longer exists');
          final current = SwapRequest.fromDoc(snapshot);
          if (current.status != SwapStatus.accepted &&
              current.status != SwapStatus.completed) {
            throw StateError('Only accepted requests can be completed');
          }
          final listingIds = <String>[
            current.listingId,
            if (current.offeredListingId.isNotEmpty) current.offeredListingId,
          ];
          // Firestore needs all reads before writes.
          for (var i = 0; i < listingIds.length; i++) {
            final doc = await transaction.get(
              _db.collection('listings').doc(listingIds[i]),
            );
            final data = doc.data();
            final expectedOwner = i == 0
                ? current.ownerId
                : current.requesterId;
            if (data == null || data['ownerId'] != expectedOwner) {
              throw StateError('A listing is missing or its owner changed');
            }
            if (data['status'] != 'available' &&
                !(data['status'] == 'swapped' &&
                    (data['completionRequestId'] == null ||
                        data['completionRequestId'] == current.id))) {
              throw StateError(
                'A listing was already swapped in another request',
              );
            }
          }
          for (final id in listingIds) {
            transaction.update(_db.collection('listings').doc(id), {
              'status': 'swapped',
              'completionRequestId': current.id,
            });
          }
          transaction.update(requestDoc, {'status': 'completed'});
          for (final uid in [current.ownerId, current.requesterId]) {
            transaction.set(
              _db
                  .collection('users')
                  .doc(uid)
                  .collection('completed_swaps')
                  .doc(current.id),
              {'completed': true},
            );
          }
          if (current.status != SwapStatus.completed) {
            for (final uid in [current.ownerId, current.requesterId]) {
              transaction.set(
                _db
                    .collection('users')
                    .doc(uid)
                    .collection('notifications')
                    .doc('completed_${current.id}'),
                {
                  'title': AppStrings.notifCompletedTitle,
                  'body': AppStrings.notifCompletedBody,
                  'type': 'review',
                  'relatedId': current.id,
                  'read': false,
                  'createdAt': FieldValue.serverTimestamp(),
                },
              );
            }
          }
        })
        .timeout(const Duration(seconds: 25));
  }

  void _notify({
    required WriteBatch batch,
    required String uid,
    required String title,
    required String body,
    required String type,
    required String relatedId,
  }) {
    final doc = _db
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .doc();
    batch.set(doc, {
      'title': title,
      'body': body,
      'type': type,
      'relatedId': relatedId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
