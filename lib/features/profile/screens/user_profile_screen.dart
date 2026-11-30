import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/app_user.dart';
import '../../../models/review.dart';
import '../../../providers/misc_providers.dart';

class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = ModalRoute.of(context)!.settings.arguments as String;
    final profile = context.read<ProfileProvider>();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.profile)),
      body: StreamBuilder<AppUser?>(
        stream: profile.watchUser(uid),
        builder: (context, userSnap) {
          final user = userSnap.data;
          return StreamBuilder<List<Review>>(
            stream: profile.watchReviewsFor(uid),
            builder: (context, reviewSnap) {
              final reviews = reviewSnap.data ?? [];
              return ListView(
                padding: const EdgeInsets.all(AppSizes.pagePadding),
                children: [
                  const SizedBox(height: AppSizes.md),
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(
                      Icons.person,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    user?.name ?? '',
                    style: text.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RatingStars(rating: user?.ratingAvg ?? 0, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        '(${user?.ratingCount ?? 0})',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                  StreamBuilder<int>(
                    stream: profile.watchCompletedSwapCount(uid),
                    builder: (context, countSnap) => Text(
                      countSnap.hasError
                          ? 'تعذّر تحميل عدد التبادلات'
                          : countSnap.hasData
                          ? '${countSnap.data} تبادل مكتمل'
                          : 'جارٍ تحميل التبادلات...',
                      textAlign: TextAlign.center,
                      style: text.bodyMedium,
                    ),
                  ),
                  if ((user?.bio ?? '').isNotEmpty) ...[
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      user!.bio,
                      style: text.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: AppSizes.lg),

                  Text(AppStrings.ratingsAndReviews, style: text.titleMedium),
                  const SizedBox(height: AppSizes.sm),
                  if (reviews.isEmpty)
                    Text(
                      AppStrings.emptyNotifications,
                      style: text.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    )
                  else
                    ...reviews.map(
                      (r) => Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSizes.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      r.authorName,
                                      style: text.titleSmall,
                                    ),
                                  ),
                                  RatingStars(
                                    rating: r.rating.toDouble(),
                                    size: 16,
                                  ),
                                ],
                              ),
                              if (r.comment.isNotEmpty) ...[
                                const SizedBox(height: AppSizes.xs),
                                Text(
                                  r.comment,
                                  style: text.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
