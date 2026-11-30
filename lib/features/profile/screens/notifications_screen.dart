import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/review.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/misc_providers.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().uid ?? '';
    final profile = context.read<ProfileProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.notifications)),
      body: StreamBuilder<List<AppNotification>>(
        stream: profile.watchNotifications(uid),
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
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none,
              title: AppStrings.emptyNotifications,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
            itemBuilder: (_, i) {
              final n = items[i];
              return Card(
                color: n.read
                    ? null
                    : Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: Icon(
                      switch (n.type) {
                        'request' => Icons.swap_horiz,
                        'chat' => Icons.chat_bubble_outline,
                        'review' => Icons.star_outline,
                        _ => Icons.notifications_outlined,
                      },
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  title: Text(n.title),
                  subtitle: Text(n.body),
                  onTap: () {
                    profile.markNotificationRead(uid, n.id);
                    if (n.type == 'request' || n.type == 'review') {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.requestDetails,
                        arguments: n.relatedId,
                      );
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
