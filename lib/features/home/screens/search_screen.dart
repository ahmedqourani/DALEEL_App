import '../../listings/screens/listing_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/listing_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/listing.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/listings_provider.dart';
import '../../../providers/misc_providers.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _query;
  @override
  void initState() {
    super.initState();
    _query = TextEditingController(
      text: context.read<ListingsProvider>().query,
    );
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listings = context.watch<ListingsProvider>();
    final uid = context.read<AuthProvider>().uid ?? '';
    final profile = context.read<ProfileProvider>();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: false,
          controller: _query,
          onChanged: listings.setQuery,
          decoration: const InputDecoration(
            hintText: AppStrings.searchHint,
            prefixIcon: Icon(Icons.search),
            contentPadding: EdgeInsets.symmetric(horizontal: 16),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: () => _openFilters(context, listings),
          ),
        ],
      ),
      body: StreamBuilder<List<Listing>>(
        stream: listings.watchAvailable(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting &&
              !snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return EmptyState(
              icon: Icons.wifi_off_rounded,
              title: 'تعذّر تحميل النتائج',
              body: 'راجع اتصالك وحاول تاني.',
              buttonLabel: 'حاول تاني',
              onButton: () => setState(() {}),
            );
          }
          final results = listings.applySearch(snap.data ?? []);
          if (results.isEmpty) {
            return EmptyState(
              icon: Icons.search_off,
              title: AppStrings.noResultsTitle,
              body: AppStrings.noResultsBody,
              buttonLabel: AppStrings.browseCategories,
              onButton: () => Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.home,
                (_) => false,
              ),
            );
          }
          return StreamBuilder<Set<String>>(
            stream: profile.watchFavoriteIds(uid),
            builder: (context, favSnap) {
              final favs = favSnap.data ?? {};
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Text('${results.length} نتيجة'),
                        const Spacer(),
                        if (listings.filterCategory != null ||
                            listings.filterCondition != null)
                          TextButton(
                            onPressed: listings.clearFilters,
                            child: const Text('مسح الفلاتر'),
                          ),
                      ],
                    ),
                  ),
                  if (listings.filterCategory != null ||
                      listings.filterCondition != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          if (listings.filterCategory != null)
                            Chip(label: Text(listings.filterCategory!)),
                          if (listings.filterCondition != null)
                            Chip(label: Text(listings.filterCondition!)),
                        ],
                      ),
                    ),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(AppSizes.pagePadding),
                      itemCount: results.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: AppSizes.sm,
                            crossAxisSpacing: AppSizes.sm,
                            childAspectRatio: 0.68,
                          ),
                      itemBuilder: (_, i) {
                        final l = results[i];
                        return ListingCard(
                          listing: l,
                          heroTag: 'search_screen-${l.id}-$i',
                          isFavorite: favs.contains(l.id),
                          onFavoriteTap: () => profile.toggleFavorite(
                            uid,
                            l.id,
                            favs.contains(l.id),
                          ),
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.listingDetails,
                            arguments: ListingDetailsArgs(
                              l,
                              heroTag: 'search_screen-${l.id}-$i',
                            ),
                          ),
                        );
                      },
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

  void _openFilters(BuildContext context, ListingsProvider listings) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.filter,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSizes.md),
                Text(
                  AppStrings.category,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Wrap(
                  spacing: AppSizes.sm,
                  children: AppStrings.categoryList
                      .map(
                        (c) => ChoiceChip(
                          label: Text(c),
                          selected: listings.filterCategory == c,
                          onSelected: (sel) {
                            listings.setFilters(
                              category: sel ? c : null,
                              condition: listings.filterCondition,
                            );
                            setSheetState(() {});
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: AppSizes.md),
                Text(
                  AppStrings.condition,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Wrap(
                  spacing: AppSizes.sm,
                  children: AppStrings.conditionList
                      .map(
                        (c) => ChoiceChip(
                          label: Text(c),
                          selected: listings.filterCondition == c,
                          onSelected: (sel) {
                            listings.setFilters(
                              category: listings.filterCategory,
                              condition: sel ? c : null,
                            );
                            setSheetState(() {});
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: AppSizes.md),
                TextButton(
                  onPressed: () {
                    listings.clearFilters();
                    setSheetState(() {});
                  },
                  child: const Text('مسح الفلاتر'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}