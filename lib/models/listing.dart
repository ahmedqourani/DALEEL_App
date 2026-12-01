import 'package:cloud_firestore/cloud_firestore.dart';

enum ListingStatus { available, swapped }

class Listing {
  final String id;
  final String ownerId;
  final String ownerName;
  final String title;
  final String description;
  final String category;
  final String condition;
  final List<String> images;

  final String wantedInReturn;

  final ListingStatus status;
  final DateTime createdAt;

  const Listing({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.title,
    required this.description,
    required this.category,
    required this.condition,
    required this.images,
    required this.wantedInReturn,
    required this.status,
    required this.createdAt,
  });

  factory Listing.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Listing(
      id: doc.id,
      ownerId: d['ownerId'] ?? '',
      ownerName: d['ownerName'] ?? '',
      title: d['title'] ?? '',
      description: d['description'] ?? '',
      category: d['category'] ?? '',
      condition: d['condition'] ?? '',
      images: List<String>.from(d['images'] ?? []),
      wantedInReturn: d['wantedInReturn'] ?? '',
      status: d['status'] == 'swapped'
          ? ListingStatus.swapped
          : ListingStatus.available,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'ownerId': ownerId,
    'ownerName': ownerName,
    'title': title,
    // Lowercase copy for search.
    'titleLower': title.toLowerCase(),
    'description': description,
    'category': category,
    'condition': condition,
    'images': images,
    'wantedInReturn': wantedInReturn,
    'status': status.name,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
