import 'package:flutter/material.dart';

import '../../models/swap_request.dart';
import '../constants/app_strings.dart';
import '../theme/app_theme.dart';

class StatusChip extends StatelessWidget {
  final SwapStatus status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    // Color per status.
    final (Color bg, String label) = switch (status) {
      SwapStatus.pending => (AppColors.warning, AppStrings.statusPending),
      SwapStatus.accepted => (AppColors.success, AppStrings.statusAccepted),
      SwapStatus.declined => (AppColors.danger, AppStrings.statusDeclined),
      SwapStatus.completed => (AppColors.primary, AppStrings.statusCompleted),
      SwapStatus.cancelled => (
        AppColors.textSecondary,
        AppStrings.statusCancelled,
      ),
    };
    final foreground = Theme.of(context).brightness == Brightness.dark
        ? switch (status) {
            SwapStatus.pending => const Color(0xFFFFD479),
            SwapStatus.accepted => const Color(0xFFA7D99B),
            SwapStatus.declined => const Color(0xFFFFACAC),
            SwapStatus.completed => AppColors.bright,
            SwapStatus.cancelled => const Color(0xFFB2C8CF),
          }
        : bg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class RatingStars extends StatelessWidget {
  final double rating;

  final ValueChanged<int>? onRate;
  final double size;

  const RatingStars({
    super.key,
    required this.rating,
    this.onRate,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < rating.round();
        return InkWell(
          onTap: onRate == null ? null : () => onRate!(i + 1),
          child: Icon(
            filled ? Icons.star : Icons.star_border,
            size: size,
            color: Theme.of(context).colorScheme.primary,
          ),
        );
      }),
    );
  }
}