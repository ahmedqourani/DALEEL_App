import '../widgets/live_chat_peer.dart';
import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/motion_feedback.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/chat.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/misc_providers.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().uid ?? '';
    final chats = context.read<ChatProvider>();

    return EntranceScope(
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.chats)),
        body: StreamBuilder<List<Chat>>(
          stream: chats.watchMine(uid),
          builder: (context, snap) {
            if (snap.hasError) {
              return const EmptyState(
                icon: Icons.wifi_off_rounded,
                title: 'تعذّر تحميل البيانات',
                body: 'راجع اتصالك وافتح الصفحة من جديد.',
              );
            }
            final items = snap.data ?? [];
            if (snap.connectionState == ConnectionState.waiting) {
              return const LoadingSkeleton();
            }
            if (items.isEmpty) {
              return const EmptyState(
                icon: Icons.chat_bubble_outline,
                title: AppStrings.emptyChats,
                body: AppStrings.chatHintAccepted,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(AppSizes.pagePadding),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
              itemBuilder: (_, i) {
                final chat = items[i];
                return EntranceItem(
                  key: ValueKey(chat.id),
                  id: chat.id,
                  index: i,
                  child: Card(
                    child: ListTile(
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.chatRoom,
                        arguments: chat,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Icon(
                          Icons.person_outline,
                          color: AppColors.primary,
                        ),
                      ),
                      trailing: chat.isUnreadFor(uid)
                          ? const Badge(backgroundColor: AppColors.danger)
                          : null,
                      title: LiveChatPeer(
                        chat: chat,
                        viewerUid: uid,
                        builder: (context, name, photoUrl) => Text(
                          name,
                          style: TextStyle(
                            fontWeight: chat.isUnreadFor(uid)
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      subtitle: Text(
                        chat.lastMessage.isEmpty ? '...' : chat.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
