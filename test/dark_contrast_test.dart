import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_app/core/theme/app_theme.dart';
import 'package:swap_app/core/widgets/app_bottom_bar.dart';
import 'package:swap_app/core/widgets/listing_card.dart';
import 'package:swap_app/core/widgets/section_header.dart';
import 'package:swap_app/models/listing.dart';

void main() {
  testWidgets('dark surfaces and reserved add action stay readable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final family in ['Zain', 'Poppins']) {
      final font = FontLoader(family);
      font.addFont(
        rootBundle.load(
          'assets/fonts/${family.toLowerCase()}/$family-Regular.ttf',
        ),
      );
      await font.load();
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
    final icons = FontLoader('MaterialIcons');
    icons.addFont(
      Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
    );
    await icons.load();
    final listing = Listing(
      id: 'sample',
      ownerId: 'owner',
      ownerName: 'owner',
      title: 'دفتر ملاحظات',
      description: '',
      category: 'أدوات مكتبية',
      condition: 'كالجديد',
      images: const [],
      wantedInReturn: 'كتاب أو أدوات مكتبية',
      status: ListingStatus.available,
      createdAt: DateTime(2026),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: RepaintBoundary(
            key: const Key('preview'),
            child: Scaffold(
              appBar: AppBar(title: const Text('دليل')),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SectionHeader(title: 'الأقسام', onViewAll: () {}),
                  const SizedBox(height: 16),
                  const Text('ضافوه مؤخراً'),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 290,
                    child: Row(
                      children: [
                        Expanded(
                          child: ListingCard(
                            listing: listing,
                            isFavorite: false,
                            onTap: () {},
                            onFavoriteTap: () {},
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ListingCard(
                            listing: listing,
                            isFavorite: false,
                            onTap: () {},
                            onFavoriteTap: () {},
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('عايز في المقابل'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: AppColors.primaryLight,
                    child: const Text(
                      'كتاب أو أدوات مكتبية',
                      style: TextStyle(color: AppColors.text),
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: AppBottomBar(
                index: 0,
                onSelected: (_) {},
                onAdd: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final add = tester.getRect(find.byType(FloatingActionButton));
    final card = tester.getRect(find.byType(ListingCard).first);
    expect(add.top, greaterThan(card.bottom));
    expect(add.center.dx, closeTo(195, 0.1));
    final home = tester.getRect(find.text('الرئيسية'));
    expect(home.left, greaterThan(add.right));
    final dock = tester.getRect(find.byKey(const Key('nav-dock')));
    expect(add.center.dy, closeTo(dock.top, 0.1));
    expect(
      tester
          .widget<FloatingActionButton>(find.byType(FloatingActionButton))
          .backgroundColor,
      AppColors.addAction,
    );
    final pill = tester.widget<Text>(find.text('عرض الكل'));
    expect(pill.style?.color, AppColors.text);
    await expectLater(
      find.byKey(const Key('preview')),
      matchesGoldenFile('goldens/dark_contrast.png'),
    );
  });
}
