import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../models/listing.dart';
import '../../../models/swap_request.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/listings_provider.dart';
import '../../../providers/requests_provider.dart';

class SendSwapRequestScreen extends StatefulWidget {
  const SendSwapRequestScreen({super.key});

  @override
  State<SendSwapRequestScreen> createState() => _SendSwapRequestScreenState();
}

class _SendSwapRequestScreenState extends State<SendSwapRequestScreen> {
  final _message = TextEditingController();
  Listing? _offered;

  Future<void> _send(Listing target) async {
    if (_offered == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text(AppStrings.offerOneOfYours)));
      return;
    }
    final auth = context.read<AuthProvider>();
    final request = SwapRequest(
      id: '',
      listingId: target.id,
      listingTitle: target.title,
      listingImage: target.images.isEmpty ? '' : target.images.first,
      ownerId: target.ownerId,
      ownerName: target.ownerName,
      requesterId: auth.uid ?? '',
      requesterName: auth.profile?.name ?? '',
      offeredListingId: _offered!.id,
      offeredTitle: _offered!.title,
      offeredImage: _offered!.images.isEmpty ? '' : _offered!.images.first,
      message: _message.text.trim(),
      status: SwapStatus.pending,
      createdAt: DateTime.now(),
    );
    final id = await context.read<RequestsProvider>().sendRequest(request);
    if (!mounted) return;
    if (id != null) {
      Navigator.pushReplacementNamed(context, AppRoutes.swapRequestSent);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.read<RequestsProvider>().error ??
                AppStrings.somethingWentWrong,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = ModalRoute.of(context)!.settings.arguments as Listing;
    final uid = context.read<AuthProvider>().uid ?? '';
    final busy = context.watch<RequestsProvider>().busy;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.sendSwapRequest)),
      body: StreamBuilder<List<Listing>>(
        stream: context.read<ListingsProvider>().watchMine(uid),
        builder: (context, snap) {
          final mine = (snap.data ?? [])
              .where((l) => l.status == ListingStatus.available)
              .toList();
          return ListView(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            children: [
              Text(target.title, style: text.titleMedium),
              Text(
                '${AppStrings.ownerLabel}: ${target.ownerName}',
                style: text.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSizes.lg),

              Text(AppStrings.offerOneOfYours, style: text.titleSmall),
              const SizedBox(height: AppSizes.sm),
              if (mine.isEmpty)
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.add,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: const Text(AppStrings.addListing),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.addListing),
                  ),
                )
              else
                RadioGroup<String>(
                  groupValue: _offered?.id,
                  onChanged: (id) {
                    if (id != null) {
                      setState(
                        () => _offered = mine.firstWhere((l) => l.id == id),
                      );
                    }
                  },
                  child: Column(
                    children: mine
                        .map(
                          (l) => Card(
                            color: _offered?.id == l.id
                                ? AppColors.primaryLight
                                : null,
                            child: RadioListTile<String>(
                              value: l.id,
                              title: Text(
                                l.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(l.condition),
                              activeColor: AppColors.primary,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              const SizedBox(height: AppSizes.lg),

              Text(AppStrings.messageToOwner, style: text.titleSmall),
              const SizedBox(height: AppSizes.sm),
              TextField(
                controller: _message,
                maxLines: 3,
                decoration: const InputDecoration(),
              ),
              const SizedBox(height: AppSizes.lg),
              PrimaryButton(
                label: AppStrings.sendRequest,
                haptic: true,
                busy: busy,
                onPressed: () => _send(target),
              ),
            ],
          );
        },
      ),
    );
  }
}
