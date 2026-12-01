import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:swap_app/core/theme/app_theme.dart';

import 'package:swap_app/features/auth/screens/onboarding_screen.dart';
import 'package:swap_app/features/auth/screens/intro_art.dart';

void main() {
  testWidgets('final intro views render at high resolution', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    for (final family in ['Zain', 'Changa']) {
      final f = FontLoader(family);
      f.addFont(
        rootBundle.load(
          'assets/fonts/${family.toLowerCase()}/$family-${family == 'Changa' ? 'ExtraBold' : 'Regular'}.ttf',
        ),
      );
      await f.load();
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
    final icon = FontLoader('MaterialIcons');
    icon.addFont(
      Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
    );
    await icon.load();
    const out = String.fromEnvironment(
      'DALIL_INTRO_SCREENSHOT_DIR',
      defaultValue: 'build/intro-review',
    );
    Directory(out).createSync(recursive: true);
    for (int i = -1; i < 3; i++) {
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: i < 0
                ? dalilSplashContent()
                : dalilOnboardingPage(i, onNext: () {}, onSkip: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 3);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$out/${i < 0 ? 'splash' : 'onboarding-${i + 1}'}.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('onboarding works at small phone size', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routes: {'/login': (_) => const Scaffold(body: Text('login'))},
        home: const OnboardingScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('التالي').first);
    await tester.pumpAndSettle();
    expect(find.text('صوّرها، وقول عايز إيه'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('التالي').first);
    await tester.pumpAndSettle();
    expect(find.text('يلا نبدأ'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('يلا نبدأ'));
    await tester.pumpAndSettle();
    expect(find.text('login'), findsOneWidget);
  });
}
