import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/review.dart';
import '../../../models/swap_request.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/misc_providers.dart';

class RateUserScreen extends StatefulWidget {
  const RateUserScreen({super.key});

  @override
  State<RateUserScreen> createState() => _RateUserScreenState();
}

class _RateUserScreenState extends State<RateUserScreen> {
  int _rating = 5;
  bool _busy = false;
  final _comment = TextEditingController();

  Future<void> _submit(SwapRequest r) async {
    final auth = context.read<AuthProvider>();
    final uid = auth.uid ?? '';
    final isOwner = r.ownerId == uid;
    final review = Review(
      id: '',
      // Rate the other side of the swap.
      targetUserId: isOwner ? r.requesterId : r.ownerId,
      authorId: uid,
      authorName: auth.profile?.name ?? '',
      rating: _rating,
      comment: _comment.text.trim(),
      requestId: r.id,
      createdAt: DateTime.now(),
    );
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await context.read<ProfileProvider>().addReview(review);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر حفظ التقييم. تحقق من الاتصال ثم حاول مجدداً.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = ModalRoute.of(context)!.settings.arguments as SwapRequest;
    final uid = context.read<AuthProvider>().uid ?? '';
    final otherName = r.ownerId == uid ? r.requesterName : r.ownerName;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.rateYourSwap)),
      body: Padding(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSizes.lg),
            Text(
              otherName,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSizes.sm),
            Text(
              AppStrings.rateUserBody,
              style: text.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSizes.lg),
            Center(
              child: RatingStars(
                rating: _rating.toDouble(),
                size: 40,
                onRate: (v) => setState(() => _rating = v),
              ),
            ),
            const SizedBox(height: AppSizes.lg),
            TextField(
              controller: _comment,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: AppStrings.writeCommentHint,
              ),
            ),
            const SizedBox(height: AppSizes.lg),
            PrimaryButton(
              label: AppStrings.submitRating,
              busy: _busy,
              onPressed: () => _submit(r),
            ),
          ],
        ),
      ),
    );
  }
}