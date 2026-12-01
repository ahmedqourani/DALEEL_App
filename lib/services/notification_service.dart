import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_routes.dart';
import '../models/chat.dart';
import '../providers/auth_provider.dart';
import '../providers/misc_providers.dart';
import 'chat_service.dart';
import 'user_service.dart';

final dalilNavigatorKey = GlobalKey<NavigatorState>();

// Local alerts only, no server push. Android may stop it in the background.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();
  static const _native = MethodChannel('dalil/notifications');
  String? activeChatId;
  bool navigationReady = false;
  String? _pendingChat;
  String? _uid;
  bool _started = false;
  StreamSubscription<List<Chat>>? _subscription;
  final Map<String, DateTime> _latest = {};
  bool _baseline = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    _native.setMethodCallHandler((call) async {
      if (call.method == 'openChat' && call.arguments is String) {
        _pendingChat = call.arguments as String;
        await openPending();
      }
    });
    try {
      await _native.invokeMethod('createChannel');
      _pendingChat = await _native.invokeMethod<String>('initialChat');
    } catch (_) {}
    await openPending();
  }

  Future<void> bindUser(String? uid, ChatProvider provider) async {
    if (_uid == uid) return;
    _uid = uid;
    await _subscription?.cancel();
    _subscription = null;
    _latest.clear();
    _baseline = false;
    if (uid == null) {
      _pendingChat = null;
      try {
        await _native.invokeMethod('clear');
      } catch (_) {}
      return;
    }
    try {
      await _native.invokeMethod('requestPermission');
    } catch (_) {}
    if (_uid != uid) return;
    _subscription = provider
        .watchMine(uid)
        .listen(
          (chats) {
            if (_uid != uid) return;
            for (final chat in chats) {
              final previous = _latest[chat.id];
              _latest[chat.id] = chat.lastMessageAt;
              final foreground =
                  WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed;
              if (_baseline &&
                  chat.isUnreadFor(uid) &&
                  (previous == null || chat.lastMessageAt.isAfter(previous)) &&
                  !(foreground && activeChatId == chat.id)) {
                unawaited(_show(chat, uid));
              }
            }
            _baseline = true;
          },
          onError: (Object _) {
          },
        );
    unawaited(UserService().repairCompletedSwapCounts(uid).catchError((_) {}));
    await openPending();
  }

  Future<void> _show(Chat chat, String uid) async {
    if (_uid != uid) return;
    final names = chat.participantNames.entries.where((e) => e.key != uid);
    try {
      await _native.invokeMethod('show', {
        'title': names.isEmpty ? 'رسالة جديدة' : names.first.value,
        'body': chat.lastMessage,
        'chatId': chat.id,
      });
    } catch (_) {}
  }

  Future<void> stop() async {
    _uid = null;
    _pendingChat = null;
    activeChatId = null;
    navigationReady = false;
    await _subscription?.cancel();
    _subscription = null;
    _latest.clear();
    _baseline = false;
    try {
      await _native.invokeMethod('clear');
    } catch (_) {}
  }

  Future<void> openPending() async {
    final id = _pendingChat;
    final uid = _uid;
    if (!navigationReady ||
        id == null ||
        id.isEmpty ||
        uid == null ||
        dalilNavigatorKey.currentState == null) {
      return;
    }
    _pendingChat = null;
    try {
      final chat = await ChatService().findByRequest(id);
      if (_uid == uid && chat != null && chat.participantIds.contains(uid)) {
        dalilNavigatorKey.currentState?.pushNamed(
          AppRoutes.chatRoom,
          arguments: chat,
        );
      }
    } catch (_) {}
  }
}

class NotificationHost extends StatefulWidget {
  const NotificationHost({super.key, required this.child});
  final Widget child;
  @override
  State<NotificationHost> createState() => _NotificationHostState();
}

class _NotificationHostState extends State<NotificationHost> {
  String? _bound;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(NotificationService.instance.start());
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final uid = auth.uid;
    if (auth.status != AuthStatus.unknown && _bound != uid) {
      _bound = uid;
      final provider = context.read<ChatProvider>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(NotificationService.instance.bindUser(uid, provider));
        }
      });
    }
    return widget.child;
  }
}
