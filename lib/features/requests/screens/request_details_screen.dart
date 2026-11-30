import '../../../core/widgets/motion_feedback.dart';
import 'package:flutter/services.dart';
import '../../../core/widgets/swap_success_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/swap_request.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/misc_providers.dart';
import '../../../providers/requests_provider.dart';

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class RequestDetailsScreen extends StatelessWidget {
  const RequestDetailsScreen({super.key});

  Future<void> _complete(
    BuildContext context,
    RequestsProvider requests,
    SwapRequest request, {
    bool celebrate = true,
  }) async {
    try {
      await requests.complete(request);
      if (!context.mounted) return;
      if (celebrate) {
        HapticFeedback.mediumImpact();
        await showSwapSuccess(context);
      } else {
        _toast(context, 'تم تحديث حالة التبديل والإعلانات');
      }
    } catch (_) {
      if (!context.mounted) return;
      _toast(
        context,
        'تعذر تحديث التبديل. تحقق من الاتصال والقواعد ثم حاول مجدداً.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = ModalRoute.of(context)!.settings.arguments as String;
    final requests = context.watch<RequestsProvider>();
    final chats = context.read<ChatProvider>();
    final uid = context.read<AuthProvider>().uid ?? '';
    final text = Theme.of(context).textTheme;

    return StreamBuilder<SwapRequest?>(
      stream: requests.watchOne(id),
      builder: (context, snap) {
        final r = snap.data;
        if (r == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final isOwner = r.ownerId == uid;

        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.swapRequests),
            actions: [
              Padding(
                padding: const EdgeInsets.all(AppSizes.md),
                child: StatusChip(status: r.status),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            children: [
              _itemRow(context, AppStrings.listingDetails, r.listingTitle),
              Center(
                child: Icon(
                  Icons.swap_vert,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
              ),
              _itemRow(context, AppStrings.offerOneOfYours, r.offeredTitle),
              const SizedBox(height: AppSizes.md),

              _itemRow(context, AppStrings.ownerLabel, r.ownerName),
              _itemRow(context, AppStrings.sendSwapRequest, r.requesterName),

              if (r.message.isNotEmpty) ...[
                const SizedBox(height: AppSizes.md),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.md),
                    child: Text(r.message),
                  ),
                ),
              ],
              const SizedBox(height: AppSizes.lg),

              if (r.status == SwapStatus.pending && isOwner) ...[
                PrimaryButton(
                  label: AppStrings.accept,
                  onPressed: () async {
                    try {
                      await requests.accept(r);
                      HapticFeedback.mediumImpact();
                    } catch (_) {
                      if (context.mounted) {
                        _toast(context, AppStrings.somethingWentWrong);
                      }
                    }
                  },
                ),
                const SizedBox(height: AppSizes.sm),
                OutlinedButton(
                  onPressed: () => requests.decline(r),
                  child: const Text(AppStrings.decline),
                ),
              ],
              if (r.status == SwapStatus.pending && !isOwner)
                OutlinedButton(
                  onPressed: () => requests.cancel(r.id),
                  child: const Text(AppStrings.cancelRequest),
                ),
              if (r.status == SwapStatus.accepted) ...[
                PrimaryButton(
                  label: AppStrings.chats,
                  onPressed: () async {
                    try {
                      // Creates the chat if it does not exist yet.
                      final chat = await chats.getOrCreateChat(
                        requestId: r.id,
                        ownerId: r.ownerId,
                        ownerName: r.ownerName,
                        requesterId: r.requesterId,
                        requesterName: r.requesterName,
                      );
                      if (!context.mounted) return;
                      Navigator.pushNamed(
                        context,
                        AppRoutes.chatRoom,
                        arguments: chat,
                      );
                    } catch (_) {
                      if (context.mounted) {
                        _toast(context, AppStrings.somethingWentWrong);
                      }
                    }
                  },
                ),
                if (isOwner) ...[
                  const SizedBox(height: AppSizes.sm),
                  PressFeedback(
                    enabled: !requests.busy,
                    child: OutlinedButton(
                      onPressed: requests.busy
                          ? null
                          : () => _complete(context, requests, r),
                      child: const Text(AppStrings.markAsCompleted),
                    ),
                  ),
                ],
              ],
              if (r.status == SwapStatus.completed && isOwner) ...[
                OutlinedButton(
                  onPressed: requests.busy
                      ? null
                      : () => _complete(context, requests, r, celebrate: false),
                  child: const Text('مزامنة حالة الإعلانات'),
                ),
                const SizedBox(height: AppSizes.sm),
              ],
              if (r.status == SwapStatus.completed)
                Builder(
                  builder: (context) {
                    final alreadyRated = isOwner
                        ? r.ownerRated
                        : r.requesterRated;
                    if (alreadyRated) {
                      return Text(
                        AppStrings.statusCompleted,
                        style: text.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      );
                    }
                    return PrimaryButton(
                      label: AppStrings.rateYourSwap,
                      onPressed: () => Navigator.pushNamed(
                        context,
                        AppRoutes.rateUser,
                        arguments: r,
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _itemRow(BuildContext context, String label, String value) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: text.titleSmall),
        ],
      ),
    );
  }
}
