import '../../../core/widgets/loading_skeleton.dart';
import '../../../core/widgets/motion_feedback.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/swap_request.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/requests_provider.dart';

class SwapRequestsScreen extends StatelessWidget {
  const SwapRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().uid ?? '';
    final requests = context.read<RequestsProvider>();

    return EntranceScope(
      child: DefaultTabController(
        length: 2,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: AppSizes.sm),
              Text(
                AppStrings.swapRequests,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppSizes.sm),
              TabBar(
                tabs: [
                  Tab(text: AppStrings.incoming),
                  Tab(text: AppStrings.outgoing),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _RequestList(stream: requests.watchIncoming(uid)),
                    _RequestList(stream: requests.watchOutgoing(uid)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequestList extends StatelessWidget {
  final Stream<List<SwapRequest>> stream;

  const _RequestList({required this.stream});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SwapRequest>>(
      stream: stream,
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
            icon: Icons.swap_horiz,
            title: AppStrings.emptyRequests,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
          itemBuilder: (_, i) {
            final r = items[i];
            return EntranceItem(
              key: ValueKey(r.id),
              id: r.id,
              index: i,
              child: Card(
                child: ListTile(
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.requestDetails,
                    arguments: r.id,
                  ),
                  title: Text(
                    r.listingTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${r.requesterName} ↔ ${r.offeredTitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: StatusChip(status: r.status),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
