import 'package:flutter/services.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../services/notification_service.dart';
import '../widgets/live_chat_peer.dart';
import '../../../core/constants/app_routes.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/chat.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/misc_providers.dart';

class ChatRoomScreen extends StatefulWidget {
  const ChatRoomScreen({super.key});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen>
    with WidgetsBindingObserver {
  final _input = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {
        _seen = null;
      });
    }
  }

  String? _chatId;
  DateTime? _seen;
  Stream<List<ChatMessage>>? _messages;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final chat = ModalRoute.of(context)!.settings.arguments as Chat;
    if (_chatId != chat.id) {
      _chatId = chat.id;
      _messages = context.read<ChatProvider>().watchMessages(chat.id);
    }
    NotificationService.instance.activeChatId = chat.id;
  }

  @override
  void dispose() {
    if (NotificationService.instance.activeChatId == _chatId) {
      NotificationService.instance.activeChatId = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    _input.dispose();
    super.dispose();
  }

  void _markVisible(
    List<ChatMessage> messages,
    ChatProvider provider,
    String uid,
  ) {
    if (messages.isEmpty ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final latest = messages.last.createdAt;
    if (_seen != null && !latest.isAfter(_seen!)) return;
    _seen = latest;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        unawaited(
          provider.markRead(_chatId!, uid, latest).catchError((_) {
            _seen = null;
          }),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chat = ModalRoute.of(context)!.settings.arguments as Chat;
    final uid = context.read<AuthProvider>().uid ?? '';
    final provider = context.read<ChatProvider>();
    final otherId = chat.peerIdFor(uid);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => Navigator.maybePop(context)),
        titleSpacing: 0,
        title: InkWell(
          onTap: otherId == null
              ? null
              : () async {
                  NotificationService.instance.activeChatId = null;
                  await Navigator.pushNamed(
                    context,
                    AppRoutes.userProfile,
                    arguments: otherId,
                  );
                  if (mounted) {
                    NotificationService.instance.activeChatId = chat.id;
                    setState(() => _seen = null);
                  }
                },
          borderRadius: BorderRadius.circular(24),
          child: LiveChatPeer(
            chat: chat,
            viewerUid: uid,
            builder: (context, name, photoUrl) {
              return Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: AppColors.primaryLight,
                    foregroundImage: photoUrl.isEmpty
                        ? null
                        : NetworkImage(photoUrl),
                    child: const Icon(
                      Icons.person_outline,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              );
            },
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _messages,
              builder: (context, snap) {
                final messages = snap.data ?? [];
                if (ModalRoute.of(context)?.isCurrent == true) {
                  _markVisible(messages, provider, uid);
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(AppSizes.md),
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (_, i) {
                    final m = messages[messages.length - 1 - i];
                    final mine = m.senderId == uid;
                    return Align(
                      alignment: mine
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: AppSizes.sm),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: mine
                              ? AppColors.primary
                              : Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(mine ? 16 : 4),
                            bottomRight: Radius.circular(mine ? 4 : 16),
                          ),
                          border: mine
                              ? null
                              : Border.all(color: AppColors.stroke),
                        ),
                        child: Text(
                          m.text,
                          style: TextStyle(
                            color: mine
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.sm),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      decoration: const InputDecoration(
                        hintText: AppStrings.typeMessage,
                      ),
                      onSubmitted: (_) => _send(provider, chat.id, uid),
                    ),
                  ),
                  const SizedBox(width: AppSizes.sm),
                  CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: () => _send(provider, chat.id, uid),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _send(ChatProvider provider, String chatId, String uid) async {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    HapticFeedback.lightImpact();
    try {
      await provider.send(chatId, uid, text);
      if (mounted && _input.text == text) _input.clear();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر إرسال الرسالة. حاول مجدداً.')),
      );
    }
  }
}
