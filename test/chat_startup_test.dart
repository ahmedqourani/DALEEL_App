import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:swap_app/models/chat.dart';
import 'package:swap_app/providers/auth_provider.dart';
import 'package:swap_app/providers/listings_provider.dart';
import 'package:swap_app/providers/misc_providers.dart';
import 'package:swap_app/providers/theme_provider.dart';
import 'package:swap_app/features/auth/screens/login_screen.dart';
import 'package:swap_app/features/auth/screens/splash_screen.dart';
import 'package:swap_app/features/home/screens/home_screen.dart';
import 'package:swap_app/core/constants/app_routes.dart';
import 'package:swap_app/core/theme/app_theme.dart';
import 'package:swap_app/core/widgets/primary_button.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'petrol_screens_test.dart' as demo;

class FailedAuth extends demo.DemoAuth {
  @override
  String? get error => 'كلمة المرور غير صحيحة';
  @override
  Future<bool> signIn(String email, String password) async => false;
}

class DelayedAuth extends demo.DemoAuth {
  AuthStatus current = AuthStatus.unknown;
  @override
  AuthStatus get status => current;
  void ready() {
    current = AuthStatus.signedIn;
    notifyListeners();
  }
}

Widget frame(Widget child, AuthProvider auth) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>.value(value: auth),
    ChangeNotifierProvider<ListingsProvider>(
      create: (_) => demo.DemoListings(),
    ),
    ChangeNotifierProvider<ProfileProvider>(create: (_) => demo.DemoProfile()),
    ChangeNotifierProvider<ChatProvider>(create: (_) => demo.DemoChats()),
    ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
  ],
  child: MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    routes: {
      AppRoutes.home: (_) => const Scaffold(body: Text('home ready')),
      AppRoutes.chats: (_) => const Scaffold(body: Text('chats ready')),
    },
    home: child,
  ),
);
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('unread counts only incoming messages newer than own read marker', () {
    final t = DateTime(2026, 11, 21);
    Chat c({String sender = 'other', Map<String, DateTime> read = const {}}) =>
        Chat(
          id: 'c',
          requestId: '',
          participantIds: const ['me', 'other'],
          participantNames: const {},
          lastMessage: 'hello',
          lastMessageAt: t,
          lastSenderId: sender,
          readAt: read,
        );
    expect(c().isUnreadFor('me'), isTrue);
    expect(c(sender: 'me').isUnreadFor('me'), isFalse);
    expect(c(sender: '').isUnreadFor('me'), isFalse);
    expect(c(read: {'me': t}).isUnreadFor('me'), isFalse);
    expect(c(read: {'other': t}).isUnreadFor('me'), isTrue);
  });
  testWidgets(
    'failed login clears password but preserves email and shows error',
    (tester) async {
      await tester.pumpWidget(frame(const LoginScreen(), FailedAuth()));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'student@example.com');
      await tester.enterText(fields.at(1), 'wrong-pass');
      await tester.ensureVisible(find.byType(PrimaryButton));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      expect(find.text('student@example.com'), findsOneWidget);
      expect(find.text('wrong-pass'), findsNothing);
      expect(find.text('كلمة المرور غير صحيحة'), findsOneWidget);
    },
  );
  testWidgets('splash waits for resolved auth instead of 900ms guess', (
    tester,
  ) async {
    final auth = DelayedAuth();
    await tester.pumpWidget(frame(const SplashScreen(), auth));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('home ready'), findsNothing);
    auth.ready();
    await tester.pumpAndSettle();
    expect(find.text('home ready'), findsOneWidget);
  });
  testWidgets(
    'home chat unread badge navigates to chats at narrow phone width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        frame(const Scaffold(body: HomeScreen()), demo.DemoAuth()),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
      final badge = find.ancestor(
        of: find.byIcon(Icons.chat_bubble_outline),
        matching: find.byType(Badge),
      );
      expect(badge, findsOneWidget);
      expect(tester.widget<Badge>(badge).isLabelVisible, isTrue);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline));
      await tester.pumpAndSettle();
      expect(find.text('chats ready'), findsOneWidget);
    },
  );
}
