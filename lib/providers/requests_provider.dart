import 'package:flutter/foundation.dart';

import '../models/swap_request.dart';
import '../services/chat_service.dart';
import '../services/request_service.dart';

class RequestsProvider extends ChangeNotifier {
  final RequestService _requests;
  final ChatService _chats;

  RequestsProvider(this._requests, this._chats);

  bool busy = false;
  String? error;

  Stream<List<SwapRequest>> watchIncoming(String uid) =>
      _requests.watchIncoming(uid);
  Stream<List<SwapRequest>> watchOutgoing(String uid) =>
      _requests.watchOutgoing(uid);
  Stream<SwapRequest?> watchOne(String id) => _requests.watchOne(id);

  Future<String?> sendRequest(SwapRequest request) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final id = await _requests.sendRequest(request);
      return id;
    } catch (e) {
      error = e.toString();
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> accept(SwapRequest r) async {
    await _requests.accept(r);
    await _chats.createChat(
      requestId: r.id,
      ownerId: r.ownerId,
      ownerName: r.ownerName,
      requesterId: r.requesterId,
      requesterName: r.requesterName,
    );
  }

  Future<void> decline(SwapRequest r) => _requests.decline(r);
  Future<void> cancel(String id) => _requests.cancel(id);

  Future<void> complete(SwapRequest r) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _requests.complete(r);
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
