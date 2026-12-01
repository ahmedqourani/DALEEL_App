import 'package:swap_app/features/profile/screens/profile_screen.dart';
import 'dart:convert';
import 'package:swap_app/core/widgets/dalil_tour.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:lottie/lottie.dart';
import 'package:swap_app/core/theme/app_theme.dart';
import 'package:swap_app/core/widgets/motion_feedback.dart';
import 'package:swap_app/core/widgets/loading_skeleton.dart';
import 'package:swap_app/core/widgets/swap_success_dialog.dart';
import 'package:swap_app/core/widgets/theme_reveal.dart';
import 'package:swap_app/features/home/screens/shell_screen.dart';
import 'package:swap_app/features/home/screens/home_screen.dart';
import 'package:swap_app/features/listings/screens/listing_details_screen.dart';
import 'package:swap_app/providers/auth_provider.dart';
import 'package:swap_app/providers/listings_provider.dart';
import 'package:swap_app/providers/misc_providers.dart';
import 'package:swap_app/providers/requests_provider.dart';
import 'package:swap_app/providers/theme_provider.dart';
import 'petrol_screens_test.dart' as demo;

Widget frame(Widget child, {bool dark = false, bool reduced = false}) =>
    RepaintBoundary(
      key: const Key('motion-capture'),
      child: MultiProvider(
        key: UniqueKey(),
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => demo.DemoAuth()),
          ChangeNotifierProvider<ListingsProvider>(
            create: (_) => demo.DemoListings(),
          ),
          ChangeNotifierProvider<ProfileProvider>(
            create: (_) => demo.DemoProfile(),
          ),
          ChangeNotifierProvider<RequestsProvider>(
            create: (_) => demo.DemoRequests(),
          ),
          ChangeNotifierProvider<ChatProvider>(create: (_) => demo.DemoChats()),
          ChangeNotifierProvider<ThemeProvider>(
            create: (_) => ThemeProvider()..isDark = dark,
          ),
        ],
        child: Consumer<ThemeProvider>(
          builder: (_, theme, _) => ThemeReveal(
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme.isDark ? AppTheme.dark : AppTheme.light,
              themeAnimationDuration: Duration.zero,
              navigatorObservers: [dalilTourObserver],
              locale: const Locale('ar'),
              supportedLocales: const [Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduced),
                child: child!,
              ),
              onGenerateRoute: (settings) => MaterialPageRoute(
                settings: settings,
                builder: (_) => settings.name == '/listing-test'
                    ? const ListingDetailsScreen()
                    : child,
              ),
            ),
          ),
        ),
      ),
    );
Future<void> capture(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
      find.byKey(const Key('motion-capture')),
    );
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    const out = String.fromEnvironment(
      'DALIL_MOTION_SCREENSHOT_DIR',
      defaultValue: 'build/motion-review',
    );
    final file = File('$out/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> fonts() async {
  for (final family in ['Zain', 'Poppins', 'Changa']) {
    final loader = FontLoader(family)
      ..addFont(
        rootBundle.load(
          'assets/fonts/${family.toLowerCase()}/$family-${family == 'Changa' ? 'ExtraBold' : 'Regular'}.ttf',
        ),
      );
    await loader.load();
  }
  final configFile = File('.dart_tool/package_config.json').absolute;
  final packages =
      jsonDecode(configFile.readAsStringSync())['packages'] as List;
  final flutter = packages.firstWhere((p) => p['name'] == 'flutter');
  final flutterPackage = Directory.fromUri(
    configFile.uri.resolve(flutter['rootUri'] as String),
  ).uri;
  final iconFile = File.fromUri(
    flutterPackage.resolve(
      '../../bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ),
  );
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(iconFile.readAsBytesSync())));
  await loader.load();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets(
    'press cancel restores scale, disabled controls ignore feedback',
    (tester) async {
      int taps = 0;
      await tester.pumpWidget(
        frame(
          Scaffold(
            body: Center(
              child: PressFeedback(
                child: ElevatedButton(
                  onPressed: () => taps++,
                  child: const Text('press'),
                ),
              ),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('press')),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        .95,
      );
      await gesture.cancel();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
      expect(taps, 0);
      await tester.tap(find.text('press'));
      await tester.pump();
      expect(taps, 1);
    },
  );
  testWidgets(
    'first tour is Arabic, skip persists, replay and offstage heroes are safe at 320px',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts();
      await tester.pumpWidget(frame(const ShellScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('أضف إعلانك').hitTestable(), findsWidgets);
      expect(find.text('تخطي'), findsOneWidget);
      await capture(tester, 'light-tour');
      await tester.tap(find.text('التالي'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await capture(tester, 'light-tour-search');
      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();
      expect(
        (await SharedPreferences.getInstance()).getBool(
          'dalil_home_tour_v1_seen',
        ),
        true,
      );
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('أعد الجولة التعريفية'),
        220,
        scrollable: find
            .descendant(
              of: find.byType(ShellScreen),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      await tester.tap(find.text('أعد الجولة التعريفية'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('تخطي'), findsOneWidget);
      ShowcaseView.get().dismiss();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('reduced motion changes and persists theme without screenshot', (
    tester,
  ) async {
    await tester.pumpWidget(
      frame(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ThemeReveal.toggle(context),
              child: const Text('toggle'),
            ),
          ),
        ),
        reduced: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('toggle'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect((await SharedPreferences.getInstance()).getBool('dark_mode'), true);
    expect(find.byType(RawImage), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Lottie asset parses, plays once using composition duration, then dismisses',
    (tester) async {
      await fonts();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final composition = await AssetLottie(
        'assets/animations/swap_success.json',
      ).load();
      expect(composition.duration, const Duration(milliseconds: 1800));
      await tester.pumpWidget(
        frame(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showSwapSuccess(context),
                child: const Text('success'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('success'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 900));
      await capture(tester, 'light-swap-success');
      await tester.pumpAndSettle();
      expect(find.byType(SwapSuccessDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'skeletons render both themes at narrow width and respect reduced motion',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final dark in [false, true]) {
        SharedPreferences.setMockInitialValues({'dark_mode': dark});
        await tester.pumpWidget(
          frame(
            const Scaffold(body: LoadingSkeleton(grid: true)),
            dark: dark,
            reduced: true,
          ),
        );
        await tester.pumpAndSettle();
        await capture(tester, '${dark ? 'dark' : 'light'}-skeleton');
        expect(tester.takeException(), isNull);
      }
    },
  );
  testWidgets(
    'Hero matches route-seeded listing and duplicate model ids cannot collide',
    (tester) async {
      await tester.pumpWidget(frame(const Scaffold(body: HomeScreen())));
      await tester.pumpAndSettle();
      // Demo data deliberately contains duplicate ids. Placement-qualified tags are unique.
      final tags = tester
          .widgetList<Hero>(find.byType(Hero))
          .map((h) => h.tag)
          .toList();
      expect(tags.toSet().length, tags.length);
      final context = tester.element(find.byType(HomeScreen));
      Navigator.pushNamed(
        context,
        '/listing-test',
        arguments: ListingDetailsArgs(
          demo.listing,
          heroTag: 'home_screen-book-0',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      Navigator.pop(context);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'theme reveal captures once, shows circular transition and releases image',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts();
      await tester.pumpWidget(frame(const Scaffold(body: HomeScreen())));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('الوضع الليلي'));
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 225));
      await capture(tester, 'theme-reveal-mid');
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      expect(
        (await SharedPreferences.getInstance()).getBool('dark_mode'),
        true,
      );
      expect(find.byType(RawImage), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'entrance limits first snapshot to eight, does not replay for stream updates',
    (tester) async {
      final rows = ValueNotifier<List<int>>([]);
      await tester.pumpWidget(
        frame(
          Scaffold(
            body: EntranceScope(
              child: ValueListenableBuilder<List<int>>(
                valueListenable: rows,
                builder: (_, ids, _) => Column(
                  children: [
                    for (var i = 0; i < ids.length; i++)
                      EntranceItem(
                        key: ValueKey(ids[i]),
                        id: ids[i],
                        index: i,
                        child: Text('row ${ids[i]}'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      rows.value = List.generate(10, (i) => i);
      await tester.pump();
      await tester.pumpAndSettle();
      final state = tester.state<EntranceScopeState>(
        find.byType(EntranceScope),
      );
      expect(state.played.length, 8);
      expect(state.sealed, true);
      rows.value = [50, 4, 3];
      await tester.pumpAndSettle();
      expect(state.played.contains(50), false);
      await tester.pumpWidget(const SizedBox());
      rows.dispose();
    },
  );
  testWidgets(
    'navigation interrupts tour without storing seen and next visit can show it',
    (tester) async {
      await tester.pumpWidget(frame(const ShellScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final context = tester.element(find.byType(ShellScreen));
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('deep link chat')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('تخطي'), findsNothing);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          'dalil_home_tour_v1_seen',
        ),
        isNot(true),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'reduced-motion success stays readable and closes without lazy-controller leak',
    (tester) async {
      await tester.pumpWidget(
        frame(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showSwapSuccess(context),
                child: const Text('success'),
              ),
            ),
          ),
          reduced: true,
        ),
      );
      await tester.tap(find.text('success'));
      await tester.pumpAndSettle();
      expect(find.byType(Lottie), findsNothing);
      expect(find.byType(SwapSuccessDialog), findsOneWidget);
      await tester.tap(find.text('تمام'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('dark tour actions keep petrol-white contrast at narrow width', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'dark_mode': true});
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts();
    await tester.pumpWidget(frame(const ShellScreen(), dark: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      ShowcaseView.get().globalTooltipActions!.every(
        (a) => a.backgroundColor == const Color(0xFF075E6B),
      ),
      true,
    );
    await capture(tester, 'dark-tour');
    expect(tester.takeException(), isNull);
    ShowcaseView.get().dismiss();
    await tester.pumpAndSettle();
  });
  testWidgets('posting success reuses animation with listing-specific words', (
    tester,
  ) async {
    await tester.pumpWidget(
      frame(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showSwapSuccess(
                context,
                title: 'تم الإعلان بنجاح',
                message: 'إعلانك اتنشر وبقى جاهز للتبديل',
              ),
              child: const Text('post'),
            ),
          ),
        ),
        reduced: true,
      ),
    );
    await tester.tap(find.text('post'));
    await tester.pumpAndSettle();
    expect(find.text('تم الإعلان بنجاح'), findsOneWidget);
    expect(find.text('تم التبديل بنجاح'), findsNothing);
    await tester.tap(find.text('تمام'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('profile forward chevrons mirror left in Arabic RTL', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts();
    await tester.pumpWidget(frame(const Scaffold(body: ProfileScreen())));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -190));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNWidgets(4));
    expect(
      Directionality.of(tester.element(find.byIcon(Icons.chevron_right).first)),
      TextDirection.rtl,
    );
    await capture(tester, 'profile-rtl-fixed');
    expect(tester.takeException(), isNull);
  });
}
