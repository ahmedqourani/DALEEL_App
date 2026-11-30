import 'package:flutter/services.dart';
import '../../../core/widgets/dalil_tour.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../providers/auth_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.profile;
    final text = Theme.of(context).textTheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        children: [
          Text(
            AppStrings.yourProfile,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.md),

          GlassContainer(
            opacity: 0.5,
            padding: const EdgeInsets.all(AppSizes.md),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.primaryLight,
                  backgroundImage: (user?.photoUrl ?? '').isNotEmpty
                      ? CachedNetworkImageProvider(user!.photoUrl)
                      : null,
                  child: (user?.photoUrl ?? '').isNotEmpty
                      ? null
                      : Icon(Icons.person, size: 48, color: AppColors.primary),
                ),
                const SizedBox(height: AppSizes.sm),
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    user?.name ?? '',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AppSizes.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    RatingStars(rating: user?.ratingAvg ?? 0, size: 18),
                    const SizedBox(width: 4),
                    Text('(${user?.ratingCount ?? 0})', style: text.bodySmall),
                  ],
                ),
                if ((user?.bio ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSizes.xs),
                    child: Text(
                      user!.bio,
                      style: text.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.md),

          GlassContainer(
            opacity: 0.5,
            child: ListTile(
              leading: Icon(
                Icons.email_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: Text(AppStrings.email, style: text.labelSmall),
              subtitle: Text(user?.email ?? ''),
            ),
          ),
          if ((user?.phone ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSizes.sm),
            GlassContainer(
              opacity: 0.5,
              child: ListTile(
                leading: Icon(
                  Icons.phone_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(AppStrings.phone, style: text.labelSmall),
                subtitle: Text(user!.phone),
              ),
            ),
          ],
          const SizedBox(height: AppSizes.md),

          _menuTile(
            context,
            Icons.inventory_2_outlined,
            AppStrings.myListings,
            () => Navigator.pushNamed(context, AppRoutes.myListings),
          ),
          const SizedBox(height: AppSizes.sm),
          _menuTile(
            context,
            Icons.chat_bubble_outline,
            AppStrings.chats,
            () => Navigator.pushNamed(context, AppRoutes.chats),
          ),
          const SizedBox(height: AppSizes.sm),
          _menuTile(
            context,
            Icons.notifications_outlined,
            AppStrings.notifications,
            () {
              HapticFeedback.lightImpact();
              Navigator.pushNamed(context, AppRoutes.notifications);
            },
          ),
          const SizedBox(height: AppSizes.sm),
          _menuTile(context, Icons.edit_outlined, AppStrings.editProfile, () {
            HapticFeedback.lightImpact();
            Navigator.pushNamed(context, AppRoutes.editProfile);
          }),
          const SizedBox(height: AppSizes.lg),

          if (DalilTour.of(context) != null)
            ListTile(
              leading: const Icon(Icons.explore_outlined),
              title: const Text('أعد الجولة التعريفية'),
              onTap: DalilTour.of(context)!.replay,
            ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              HapticFeedback.lightImpact();
              await context.read<AuthProvider>().signOut();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.login,
                (_) => false,
              );
            },
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
    );
  }

  Widget _menuTile(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return GlassContainer(
      opacity: 0.5,
      onTap: onTap,
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
