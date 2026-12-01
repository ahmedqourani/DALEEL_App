import 'package:flutter/material.dart';

import '../../features/auth/screens/intro_art.dart';
import '../theme/app_theme.dart';

class StartupSplash extends StatelessWidget {
  const StartupSplash({
    super.key,
    required this.failed,
    required this.slow,
    required this.onRetry,
  });

  final bool failed;
  final bool slow;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Stack(
          children: [
            dalilSplashContent(),
            if (failed || slow)
              Positioned(
                left: 24,
                right: 24,
                bottom: 90,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          failed
                              ? 'تعذّر بدء التطبيق. حاول تاني.'
                              : 'التشغيل بياخد وقت أطول من المعتاد...',
                        ),
                        if (failed)
                          TextButton(
                            onPressed: onRetry,
                            child: const Text('إعادة المحاولة'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
