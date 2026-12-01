import 'session_streams.dart';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'cloudinary_service.dart';

import '../models/listing.dart';

class ListingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final CloudinaryService _cloudinary = CloudinaryService();

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('listings');

  // Equality filters only, so no composite index is needed. Sorted on the client.

  static List<Listing> _newestFirst(List<Listing> items) {
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Stream<List<Listing>> watchAvailable() {
    return SessionStreams.instance
        .bind(() => _col.where('status', isEqualTo: 'available').snapshots())
        .map((s) => _newestFirst(s.docs.map(Listing.fromDoc).toList()));
  }

  Stream<List<Listing>> watchByCategory(String category) {
    return SessionStreams.instance
        .bind(
          () => _col
              .where('status', isEqualTo: 'available')
              .where('category', isEqualTo: category)
              .snapshots(),
        )
        .map((s) => _newestFirst(s.docs.map(Listing.fromDoc).toList()));
  }

  Stream<List<Listing>> watchMine(String uid) {
    if (uid.isEmpty) return SessionStreams.value(const []);
    return SessionStreams.instance
        .bind(
          () => _col.where('ownerId', isEqualTo: uid).snapshots(),
          ownerUid: uid,
        )
        .map((s) => _newestFirst(s.docs.map(Listing.fromDoc).toList()));
  }

  Stream<Listing?> watchOne(String id) {
    if (id.isEmpty) return SessionStreams.value(null);
    return SessionStreams.instance
        .bind(() => _col.doc(id).snapshots())
        .map((doc) => doc.exists ? Listing.fromDoc(doc) : null);
  }

  Future<String> createListing(Listing listing, List<File> photos) async {
    final doc = _col.doc();
    final urls = await _uploadPhotos(doc.id, photos);
    await doc.set(
      Listing(
        id: doc.id,
        ownerId: listing.ownerId,
        ownerName: listing.ownerName,
        title: listing.title,
        description: listing.description,
        category: listing.category,
        condition: listing.condition,
        images: urls,
        wantedInReturn: listing.wantedInReturn,
        status: ListingStatus.available,
        createdAt: DateTime.now(),
      ).toMap(),
    );
    return doc.id;
  }

  Future<void> updateListing(String id, Map<String, dynamic> fields) async {
    if (fields.containsKey('title')) {
      fields['titleLower'] = (fields['title'] as String).toLowerCase();
    }
    await _col.doc(id).update(fields);
  }

  Future<List<String>> addPhotos(String listingId, List<File> photos) async {
    final urls = await _uploadPhotos(listingId, photos);
    await _col.doc(listingId).update({'images': FieldValue.arrayUnion(urls)});
    return urls;
  }

  Future<void> markSwapped(String id) =>
      _col.doc(id).update({'status': 'swapped'});

  Future<void> deleteListing(String id) => _col.doc(id).delete();

  Future<List<String>> _uploadPhotos(
    String listingId,
    List<File> photos,
  ) async {
    return _cloudinary.uploadImages(
      photos,
      folder: 'dalil/listings/$listingId',
    );
  }
}
