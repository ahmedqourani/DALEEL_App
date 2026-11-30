import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

Future<void> showSwapSuccess(
  BuildContext context, {
  String title = 'تم التبديل بنجاح',
  String message = 'شكرًا إنك بتدي الحاجات فرصة جديدة',
}) => showDialog<void>(
  context: context,
  builder: (_) => SwapSuccessDialog(title: title, message: message),
);

class SwapSuccessDialog extends StatefulWidget {
  const SwapSuccessDialog({
    super.key,
    this.title = 'تم التبديل بنجاح',
    this.message = 'شكرًا إنك بتدي الحاجات فرصة جديدة',
  });
  final String title;
  final String message;
  @override
  State<SwapSuccessDialog> createState() => _SwapSuccessDialogState();
}

class _SwapSuccessDialogState extends State<SwapSuccessDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            mounted &&
            ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AlertDialog(
      title: Text(widget.title, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reduced)
            Icon(
              Icons.check_circle,
              size: 100,
              color: Theme.of(context).colorScheme.primary,
            )
          else
            Lottie.asset(
              'assets/animations/swap_success.json',
              width: 160,
              height: 160,
              controller: _controller,
              repeat: false,
              onLoaded: (composition) {
                _controller.duration = composition.duration;
                _controller.forward(from: 0);
              },
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.check_circle, size: 100),
            ),
          Text(widget.message, textAlign: TextAlign.center),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('تمام'),
        ),
      ],
    );
  }
}