import 'package:provider/provider.dart';
import 'package:swap_app/core/constants/app_strings.dart';
import 'package:swap_app/models/swap_request.dart';
import 'package:swap_app/providers/requests_provider.dart';
import 'package:swap_app/services/session_streams.dart';
import 'petrol_screens_test.dart' as demo;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swap_app/core/widgets/primary_button.dart';
import 'package:swap_app/core/widgets/motion_feedback.dart';
import 'package:swap_app/core/widgets/app_bottom_bar.dart';
import 'package:swap_app/core/widgets/theme_reveal.dart';
import 'package:swap_app/features/requests/screens/swap_requests_screen.dart';
import 'package:swap_app/features/home/screens/home_screen.dart';
import 'package:swap_app/features/auth/screens/login_screen.dart';
import 'motion_batch_test.dart' as motion;

class RepeatableRequests extends demo.DemoRequests {
  @override
  Stream<List<SwapRequest>> watchIncoming(String uid) =>
      SessionStreams.value([demo.request]);
  @override
  Stream<List<SwapRequest>> watchOutgoing(String uid) =>
      SessionStreams.value([demo.request]);
}

void main() {
  final pulses = <String>[];
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    pulses.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            pulses.add(call.arguments as String);
          }
          return null;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null),
  );
  testWidgets('ordinary controls retain press scale but never vibrate', (
    tester,
  ) async {
    await tester.pumpWidget(
      motion.frame(
        Scaffold(
          body: PressFeedback(
            child: ElevatedButton(
              onPressed: () {},
              child: const Text('ordinary'),
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('ordinary')),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, .95);
    expect(pulses, isEmpty);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(pulses, isEmpty);
  });
  testWidgets(
    'primary actions are silent by default and important opt-ins pulse once on activation',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        motion.frame(
          Scaffold(
            body: Column(
              children: [
                PrimaryButton(label: 'ordinary', onPressed: () => taps++),
                PrimaryButton(
                  label: 'commit',
                  haptic: true,
                  onPressed: () => taps++,
                ),
                const PrimaryButton(
                  label: 'disabled',
                  haptic: true,
                  onPressed: null,
                ),
                PrimaryButton(
                  label: 'busy',
                  haptic: true,
                  busy: true,
                  onPressed: () => taps++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('ordinary'));
      await tester.pump();
      expect(pulses, isEmpty);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('commit')),
      );
      await tester.pump();
      await gesture.cancel();
      await tester.pump();
      expect(pulses, isEmpty);
      await tester.tap(find.text('commit'));
      await tester.pump();
      expect(pulses, ['HapticFeedbackType.lightImpact']);
      expect(taps, 2);
      await tester.tap(find.text('disabled'));
      await tester.pump();
      expect(pulses, hasLength(1));
    },
  );
  testWidgets(
    'bottom navigation and add-listing navigation make no haptic calls',
    (tester) async {
      await tester.pumpWidget(
        motion.frame(
          Scaffold(
            bottomNavigationBar: AppBottomBar(
              index: 0,
              onSelected: (_) {},
              onAdd: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        AppStrings.navHome,
        AppStrings.navRequests,
        AppStrings.navFavorites,
        AppStrings.navProfile,
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(pulses, isEmpty);
    },
  );
  testWidgets(
    'dark-mode toggle and incoming/outgoing request tabs are silent',
    (tester) async {
      await tester.pumpWidget(
        motion.frame(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => ThemeReveal.toggle(context),
                child: const Text('theme'),
              ),
            ),
          ),
          reduced: true,
        ),
      );
      await tester.tap(find.text('theme'));
      await tester.pumpAndSettle();
      expect(pulses, isEmpty);
      await tester.pumpWidget(
        motion.frame(
          ChangeNotifierProvider<RequestsProvider>(
            create: (_) => RepeatableRequests(),
            child: const SwapRequestsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final tabs = find.byType(Tab);
      await tester.tap(tabs.last);
      await tester.pumpAndSettle();
      await tester.tap(tabs.first);
      await tester.pumpAndSettle();
      expect(pulses, isEmpty);
    },
  );
  testWidgets(
    'login explicitly opts in and home notification bell pulses once',
    (tester) async {
      await tester.pumpWidget(motion.frame(const LoginScreen()));
      await tester.pumpAndSettle();
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).haptic,
        isTrue,
      );
      await tester.pumpWidget(motion.frame(const Scaffold(body: HomeScreen())));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();
      expect(pulses, ['HapticFeedbackType.lightImpact']);
    },
  );
}
