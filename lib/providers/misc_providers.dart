import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/chat.dart';
import '../models/review.dart';
import '../services/chat_service.dart';
import '../services/user_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _service;

  ChatProvider(this._service);

  Stream<List<Chat>> watchMine(String uid) => _service.watchMine(uid);
  Stream<List<ChatMessage>> watchMessages(String chatId) =>
      _service.watchMessages(chatId);

  Future<Chat?> findByRequest(String requestId) =>
      _service.findByRequest(requestId);

  Future<Chat> getOrCreateDirectChat({
    required String myId,
    required String myName,
    required String otherId,
    required String otherName,
  }) => _service.getOrCreateDirectChat(
    myId: myId,
    myName: myName,
    otherId: otherId,
    otherName: otherName,
  );

  Future<Chat> getOrCreateChat({
    required String requestId,
    required String ownerId,
    required String ownerName,
    required String requesterId,
    required String requesterName,
  }) => _service.getOrCreateChat(
    requestId: requestId,
    ownerId: ownerId,
    ownerName: ownerName,
    requesterId: requesterId,
    requesterName: requesterName,
  );

  Future<void> markRead(String chatId, String uid, DateTime seenAt) =>
      _service.markRead(chatId, uid, seenAt);

  Future<void> send(String chatId, String senderId, String text) =>
      _service.sendMessage(chatId: chatId, senderId: senderId, text: text);
}

class ProfileProvider extends ChangeNotifier {
  final UserService _service;

  ProfileProvider(this._service);

  Stream<int> watchCompletedSwapCount(String uid) =>
      _service.watchCompletedSwapCount(uid);

  Stream<AppUser?> watchUser(String uid) => _service.watchUser(uid);
  Stream<Set<String>> watchFavoriteIds(String uid) =>
      _service.watchFavoriteIds(uid);
  Stream<List<Review>> watchReviewsFor(String uid) =>
      _service.watchReviewsFor(uid);
  Stream<List<AppNotification>> watchNotifications(String uid) =>
      _service.watchNotifications(uid);

  Future<void> toggleFavorite(String uid, String listingId, bool isFav) =>
      _service.toggleFavorite(uid, listingId, isFav);

  Future<void> updateProfile(String uid, Map<String, dynamic> fields) =>
      _service.updateProfile(uid, fields);

  Future<void> addReview(Review review) => _service.addReview(review);
  Future<void> markNotificationRead(String uid, String id) =>
      _service.markNotificationRead(uid, id);
}
