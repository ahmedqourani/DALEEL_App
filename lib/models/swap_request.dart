import 'package:cloud_firestore/cloud_firestore.dart';

enum SwapStatus { pending, accepted, declined, completed, cancelled }

class SwapRequest {
  final String id;

  final String listingId;
  final String listingTitle;
  final String listingImage;
  final String ownerId;
  final String ownerName;

  final String requesterId;
  final String requesterName;
  final String offeredListingId;
  final String offeredTitle;
  final String offeredImage;

  final String message;
  final SwapStatus status;
  final DateTime createdAt;

  final bool ownerRated;
  final bool requesterRated;

  const SwapRequest({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingImage,
    required this.ownerId,
    required this.ownerName,
    required this.requesterId,
    required this.requesterName,
    required this.offeredListingId,
    required this.offeredTitle,
    required this.offeredImage,
    required this.message,
    required this.status,
    required this.createdAt,
    this.ownerRated = false,
    this.requesterRated = false,
  });

  factory SwapRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return SwapRequest(
      id: doc.id,
      listingId: d['listingId'] ?? '',
      listingTitle: d['listingTitle'] ?? '',
      listingImage: d['listingImage'] ?? '',
      ownerId: d['ownerId'] ?? '',
      ownerName: d['ownerName'] ?? '',
      requesterId: d['requesterId'] ?? '',
      requesterName: d['requesterName'] ?? '',
      offeredListingId: d['offeredListingId'] ?? '',
      offeredTitle: d['offeredTitle'] ?? '',
      offeredImage: d['offeredImage'] ?? '',
      message: d['message'] ?? '',
      status: SwapStatus.values.firstWhere(
        (s) => s.name == d['status'],
        orElse: () => SwapStatus.pending,
      ),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      ownerRated: d['ownerRated'] ?? false,
      requesterRated: d['requesterRated'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'listingId': listingId,
    'listingTitle': listingTitle,
    'listingImage': listingImage,
    'ownerId': ownerId,
    'ownerName': ownerName,
    'requesterId': requesterId,
    'requesterName': requesterName,
    'offeredListingId': offeredListingId,
    'offeredTitle': offeredTitle,
    'offeredImage': offeredImage,
    'message': message,
    'status': status.name,
    'createdAt': Timestamp.fromDate(createdAt),
    'ownerRated': ownerRated,
    'requesterRated': requesterRated,
  };
}
