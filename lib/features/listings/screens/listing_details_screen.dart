
import '../../../core/widgets/loading_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/listing.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/listings_provider.dart';
import '../../../providers/misc_providers.dart';
import '../../home/screens/home_screen.dart' show ListingImage;

class ListingDetailsArgs {
  const ListingDetailsArgs(this.listing, {this.heroTag});
  final Object? heroTag;
  final Listing listing;
}

class ListingDetailsScreen extends StatelessWidget {
  const ListingDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments;
    final initial = args is ListingDetailsArgs ? args.listing : null;
    final id = initial?.id ?? args as String;
    final listings = context.read<ListingsProvider>();
    final profile = context.read<ProfileProvider>();
    final uid = context.read<AuthProvider>().uid ?? '';
    final text = Theme.of(context).textTheme;

    return StreamBuilder<Listing?>(
      stream: listings.watchOne(id),
      initialData: initial,
      builder: (context, snap) {
        final l = snap.data;
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyState(
              icon: Icons.wifi_off_rounded,
              title: 'تعذّر تحميل الإعلان',
              body: 'راجع اتصالك بالإنترنت وحاول تاني.',
            ),
          );
        }
        if (l == null) {
          return Scaffold(
            appBar: AppBar(),
            body: snap.connectionState == ConnectionState.waiting
                ? const LoadingSkeleton(details: true)
                : const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'الإعلان غير متاح دلوقتي',
                  ),
          );
        }
        final isOwner = l.ownerId == uid;
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                leading: const Padding(
                  padding: EdgeInsets.all(8),
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: BackButton(color: AppColors.text),
                  ),
                ),
                actions: [
                  StreamBuilder<Set<String>>(
                    stream: profile.watchFavoriteIds(uid),
                    builder: (context, favSnap) {
                      final isFav = favSnap.data?.contains(l.id) ?? false;
                      return Padding(
                        padding: const EdgeInsets.all(8),
                        child: CircleAvatar(
                          backgroundColor: Colors.white,
                          child: IconButton(
                            icon: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            onPressed: () =>
                                profile.toggleFavorite(uid, l.id, isFav),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Hero(
                    tag:
                        (args is ListingDetailsArgs ? args.heroTag : null) ??
                        'listing-photo-${l.id}',
                    child: l.images.length < 2
                        ? ListingImage(
                            url: l.images.isEmpty ? '' : l.images.first,
                            height: 300,
                          )
                        : PageView(
                            children: [
                              for (final u in l.images)
                                ListingImage(url: u, height: 300),
                            ],
                          ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.pagePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSizes.sm,
                        children: [
                          _tag(
                            context,
                            AppStrings.forSwap,
                            AppColors.primaryLight,
                          ),
                          _tag(context, l.condition, AppColors.primaryLight),
                        ],
                      ),
                      const SizedBox(height: AppSizes.sm),
                      Text(
                        l.title,
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.availableForSwap,
                        style: text.titleSmall?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),

                      Text(AppStrings.wantedInReturn, style: text.titleMedium),
                      const SizedBox(height: AppSizes.xs),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSizes.md),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusCard,
                          ),
                        ),
                        child: Text(
                          l.wantedInReturn,
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),

                      Text(AppStrings.description, style: text.titleMedium),
                      const SizedBox(height: AppSizes.xs),
                      Text(
                        l.description,
                        style: text.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),

                      InkWell(
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.userProfile,
                          arguments: l.ownerId,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.primaryLight,
                              child: Icon(
                                Icons.person_outline,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: AppSizes.sm),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.ownerLabel,
                                  style: text.labelSmall?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                Text(l.ownerName, style: text.titleSmall),
                              ],
                            ),
                            const Spacer(),
                            Icon(
                              Icons.chevron_right,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSizes.xl),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: isOwner
              ? null
              : SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.pagePadding),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PrimaryButton(
                          label: AppStrings.requestSwap,
                          onPressed: () => Navigator.pushNamed(
                            context,
                            AppRoutes.sendSwapRequest,
                            arguments: l,
                          ),
                        ),
                        const SizedBox(height: AppSizes.sm),
                        OutlinedButton(
                          onPressed: () => _chatWithOwner(context, l),
                          child: const Text(AppStrings.chatWithOwner),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Future<void> _chatWithOwner(BuildContext context, Listing l) async {
    final auth = context.read<AuthProvider>();
    try {
      final chat = await context.read<ChatProvider>().getOrCreateDirectChat(
        myId: auth.uid ?? '',
        myName: auth.profile?.name ?? '',
        otherId: l.ownerId,
        otherName: l.ownerName,
      );
      if (!context.mounted) return;
      Navigator.pushNamed(context, AppRoutes.chatRoom, arguments: chat);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.somethingWentWrong)),
      );
    }
  }

  Widget _tag(BuildContext context, String label, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSizes.radiusChip),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: AppColors.text),
      ),
    );
  }
}
