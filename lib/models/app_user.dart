import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String bio;
  final String photoUrl;

  final double ratingAvg;
  final int ratingCount;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.bio = '',
    this.photoUrl = '',
    this.ratingAvg = 0,
    this.ratingCount = 0,
  });

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AppUser(
      id: doc.id,
      name: d['name'] ?? '',
      email: d['email'] ?? '',
      phone: d['phone'] ?? '',
      bio: d['bio'] ?? '',
      photoUrl: d['photoUrl'] ?? '',
      ratingAvg: (d['ratingAvg'] ?? 0).toDouble(),
      ratingCount: d['ratingCount'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'phone': phone,
    'bio': bio,
    'photoUrl': photoUrl,
    'ratingAvg': ratingAvg,
    'ratingCount': ratingCount,
  };

  AppUser copyWith({
    String? name,
    String? phone,
    String? bio,
    String? photoUrl,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      bio: bio ?? this.bio,
      photoUrl: photoUrl ?? this.photoUrl,
      ratingAvg: ratingAvg,
      ratingCount: ratingCount,
    );
  }
}
