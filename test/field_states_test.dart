import 'dart:io';
import 'dart:ui' as ui;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:swap_app/core/theme/app_theme.dart';
import 'package:swap_app/core/widgets/app_bottom_bar.dart';
import 'package:swap_app/providers/auth_provider.dart';
import 'package:swap_app/providers/listings_provider.dart';
import 'package:swap_app/providers/misc_providers.dart';
import 'package:swap_app/providers/requests_provider.dart';
import 'package:swap_app/providers/theme_provider.dart';
import 'package:swap_app/models/app_user.dart';
import 'package:swap_app/models/listing.dart';
import 'package:swap_app/models/chat.dart';
import 'package:swap_app/models/review.dart';
import 'package:swap_app/models/swap_request.dart';
import 'package:swap_app/features/profile/screens/edit_profile_screen.dart';
import 'package:swap_app/features/profile/screens/rate_user_screen.dart';
import 'package:swap_app/features/profile/screens/notifications_screen.dart';
import 'package:swap_app/features/profile/screens/user_profile_screen.dart';
import 'package:swap_app/features/profile/screens/profile_screen.dart';
import 'package:swap_app/features/requests/screens/send_swap_request_screen.dart';
import 'package:swap_app/features/requests/screens/swap_requests_screen.dart';
import 'package:swap_app/features/requests/screens/request_details_screen.dart';
import 'package:swap_app/features/requests/screens/swap_request_sent_screen.dart';
import 'package:swap_app/features/auth/screens/login_screen.dart';
import 'package:swap_app/features/auth/screens/intro_art.dart';
import 'package:swap_app/features/auth/screens/forgot_password_screen.dart';
import 'package:swap_app/features/auth/screens/signup_screen.dart';
import 'package:swap_app/features/auth/screens/onboarding_screen.dart';
import 'package:swap_app/features/listings/screens/my_listings_screen.dart';
import 'package:swap_app/features/listings/screens/listing_details_screen.dart';
import 'package:swap_app/features/listings/screens/add_listing_screen.dart';
import 'package:swap_app/features/favorites/screens/favorites_screen.dart';
import 'package:swap_app/features/chat/screens/chats_screen.dart';
import 'package:swap_app/features/chat/screens/chat_room_screen.dart';
import 'package:swap_app/features/home/screens/categories_screen.dart';
import 'package:swap_app/features/home/screens/category_listings_screen.dart';
import 'package:swap_app/features/home/screens/home_screen.dart';
import 'package:swap_app/features/home/screens/search_screen.dart';

const user = AppUser(
  id: 'me',
  name: 'أحمد محمد',
  email: 'demo@example.com',
  bio: 'بحب الكتب وببدّل الحاجات اللي مبقتش محتاجها',
  ratingAvg: 4.5,
  ratingCount: 8,
);
final listing = Listing(
  id: 'book',
  ownerId: 'other',
  ownerName: 'سارة أحمد',
  title: 'كتب للرسم والتصميم',
  description:
      'مجموعة كتب بحالة ممتازة. مناسبة للدراسة أو الهواية، والتبديل في مكان عام بالاتفاق.',
  category: 'كتب',
  condition: 'كالجديد',
  images: const [],
  wantedInReturn: 'أدوات رسم أو دفتر ملاحظات',
  status: ListingStatus.available,
  createdAt: DateTime(2026, 11, 21),
);
final mine = Listing(
  id: 'mine',
  ownerId: 'me',
  ownerName: user.name,
  title: 'دفتر ملاحظات',
  description: 'دفتر جديد غير مستخدم',
  category: 'أدوات',
  condition: 'جديد',
  images: const [],
  wantedInReturn: 'كتاب',
  status: ListingStatus.available,
  createdAt: DateTime(2026, 11, 20),
);
final request = SwapRequest(
  id: 'request',
  listingId: 'book',
  listingTitle: listing.title,
  listingImage: '',
  ownerId: 'me',
  ownerName: user.name,
  requesterId: 'other',
  requesterName: 'سارة أحمد',
  offeredListingId: 'mine',
  offeredTitle: mine.title,
  offeredImage: '',
  message: 'ممكن نتفق على ميعاد مناسب للتبديل؟',
  status: SwapStatus.pending,
  createdAt: DateTime(2026, 11, 21),
);
final chat = Chat(
  id: 'chat',
  requestId: 'request',
  participantIds: ['me', 'other'],
  participantNames: {'me': user.name, 'other': 'سارة أحمد'},
  lastMessage: 'تمام، نتقابل في مكان عام',
  lastMessageAt: DateTime(2026, 11, 21, 16),
  lastSenderId: 'other',
);

class DemoAuth extends ChangeNotifier implements AuthProvider {
  @override
  String? get uid => 'me';
  @override
  AppUser? get profile => user;
  @override
  AuthStatus get status => AuthStatus.signedIn;
  @override
  bool get busy => false;
  @override
  String? get error => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DemoListings extends ChangeNotifier implements ListingsProvider {
  @override
  bool get busy => false;
  @override
  String? get error => null;
  @override
  String query = '';
  @override
  String? filterCategory;
  @override
  String? filterCondition;
  @override
  Stream<List<Listing>> watchAvailable() =>
      Stream.value([listing, mine, listing, mine]);
  @override
  Stream<List<Listing>> watchMine(String uid) => Stream.value([mine]);
  @override
  Stream<List<Listing>> watchByCategory(String category) =>
      Stream.value([listing, mine]);
  @override
  Stream<Listing?> watchOne(String id) => Stream.value(listing);
  @override
  List<Listing> applySearch(List<Listing> all) => all;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DemoProfile extends ChangeNotifier implements ProfileProvider {
  @override
  Stream<int> watchCompletedSwapCount(String uid) => Stream.value(3);
  @override
  Stream<Set<String>> watchFavoriteIds(String uid) => Stream.value({'book'});
  @override
  Stream<AppUser?> watchUser(String uid) => Stream.value(user);
  @override
  Stream<List<Review>> watchReviewsFor(String uid) => Stream.value([]);
  @override
  Stream<List<AppNotification>> watchNotifications(String uid) => Stream.value([
    AppNotification(
      id: 'notice',
      title: 'طلب تبديل جديد',
      body: 'سارة بعتتلك عرض على الإعلان',
      type: 'request',
      relatedId: 'request',
      read: false,
      createdAt: DateTime(2026, 11, 21),
    ),
  ]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DemoRequests extends ChangeNotifier implements RequestsProvider {
  @override
  bool get busy => false;
  @override
  String? get error => null;
  @override
  Stream<List<SwapRequest>> watchIncoming(String uid) =>
      Stream.value([request]);
  @override
  Stream<List<SwapRequest>> watchOutgoing(String uid) =>
      Stream.value([request]);
  @override
  Stream<SwapRequest?> watchOne(String id) => Stream.value(request);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class DemoChats extends ChangeNotifier implements ChatProvider {
  @override
  Future<void> markRead(String chatId, String uid, DateTime seenAt) async {}
  @override
  Stream<List<Chat>> watchMine(String uid) => Stream.value([chat]);
  @override
  Stream<List<ChatMessage>> watchMessages(String id) => Stream.value([
    ChatMessage(
      id: 'a',
      senderId: 'other',
      text: 'أهلاً، الدفتر لسه متاح؟',
      createdAt: DateTime(2026, 11, 21, 15),
    ),
    ChatMessage(
      id: 'b',
      senderId: 'me',
      text: 'أيوه متاح، ممكن أشوف الكتاب؟',
      createdAt: DateTime(2026, 11, 21, 15, 5),
    ),
  ]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('add listing field and overlay theme regressions', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final family in ['Zain', 'Poppins', 'Changa']) {
      final font = FontLoader(family);
      font.addFont(
        rootBundle.load(
          'assets/fonts/${family.toLowerCase()}/$family-${family == 'Changa' ? 'ExtraBold' : 'Regular'}.ttf',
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
    final screens = <String, (Widget, Object?)>{
      'home': (const HomeScreen(), null),
      'requests': (const SwapRequestsScreen(), null),
      'favorites': (const FavoritesScreen(), null),
      'profile': (const ProfileScreen(), null),
      'splash': (dalilSplashContent(), null),
      'onboarding': (const OnboardingScreen(), null),
      'login': (const LoginScreen(), null),
      'signup': (const SignUpScreen(), null),
      'forgot-password': (const ForgotPasswordScreen(), null),
      'reset-email-sent': (const ResetEmailSentScreen(), null),
      'categories': (const CategoriesScreen(), null),
      'category': (const CategoryListingsScreen(), 'كتب'),
      'search': (const SearchScreen(), null),
      'listing': (const ListingDetailsScreen(), 'book'),
      'add-listing': (const AddListingScreen(), null),
      'my-listings': (const MyListingsScreen(), null),
      'send-request': (const SendSwapRequestScreen(), listing),
      'request': (const RequestDetailsScreen(), 'request'),
      'request-sent': (const SwapRequestSentScreen(), null),
      'chats': (const ChatsScreen(), null),
      'chat': (const ChatRoomScreen(), chat),
      'edit-profile': (const EditProfileScreen(), null),
      'user-profile': (const UserProfileScreen(), 'other'),
      'rate': (const RateUserScreen(), request),
      'notifications': (const NotificationsScreen(), null),
    };
    for (final dark in [false, true]) {
      for (final entry in screens.entries) {
        if (!['add-listing', 'search', 'my-listings'].contains(entry.key)) {
          continue;
        }
        for (final mode
            in entry.key == 'search'
                ? ['filters']
                : entry.key == 'my-listings'
                ? ['dialog']
                : [
                    'menu',
                    'title-focus',
                    'description-focus',
                    'wanted-focus',
                    'photo-sheet',
                    'validation',
                  ]) {
          final boundary = GlobalKey();
          final screen = entry.value.$1;
          final tab = {
            'home': 0,
            'requests': 1,
            'favorites': 2,
            'profile': 3,
          }[entry.key];
          await tester.pumpWidget(
            RepaintBoundary(
              key: boundary,
              child: MultiProvider(
                providers: [
                  ChangeNotifierProvider<AuthProvider>(
                    create: (_) => DemoAuth(),
                  ),
                  ChangeNotifierProvider<ListingsProvider>(
                    create: (_) => DemoListings(),
                  ),
                  ChangeNotifierProvider<ProfileProvider>(
                    create: (_) => DemoProfile(),
                  ),
                  ChangeNotifierProvider<RequestsProvider>(
                    create: (_) => DemoRequests(),
                  ),
                  ChangeNotifierProvider<ChatProvider>(
                    create: (_) => DemoChats(),
                  ),
                  ChangeNotifierProvider<ThemeProvider>(
                    create: (_) => ThemeProvider()..isDark = dark,
                  ),
                ],
                child: MaterialApp(
                  key: UniqueKey(),
                  debugShowCheckedModeBanner: false,
                  theme: dark ? AppTheme.dark : AppTheme.light,
                  locale: const Locale('ar'),
                  supportedLocales: const [Locale('ar')],
                  localizationsDelegates: const [
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  onGenerateRoute: (_) => MaterialPageRoute(
                    settings: RouteSettings(arguments: entry.value.$2),
                    builder: (_) => RepaintBoundary(
                      child: tab == null
                          ? screen
                          : Scaffold(
                              body: screen,
                              bottomNavigationBar: AppBottomBar(
                                index: tab,
                                onSelected: (_) {},
                                onAdd: () {},
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            tester.takeException(),
            isNull,
            reason: '${entry.key} / dark=$dark',
          );
          if (mode == 'filters') {
            await tester.tap(find.byIcon(Icons.tune));
          } else if (mode == 'dialog') {
            await tester.tap(find.byIcon(Icons.delete_outline));
          } else if (mode == 'menu') {
            await tester.tap(find.text('كتب ومراجع').first);
          } else if (mode == 'photo-sheet') {
            await tester.tap(find.byIcon(Icons.add_a_photo_outlined));
          } else if (mode == 'validation') {
            await tester.tap(find.text('انشر الإعلان'));
          } else {
            final index = mode == 'title-focus'
                ? 0
                : mode == 'description-focus'
                ? 1
                : 2;
            final field = find.byType(TextFormField).at(index);
            await tester.ensureVisible(field);
            await tester.tap(field);
            await tester.enterText(field, 'وصف واضح للحاجة وحالتها');
            expect(
              Theme.of(tester.element(field)).inputDecorationTheme.fillColor,
              dark ? const Color(0xFF1B252A) : Colors.white,
            );
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$mode dark=$dark');
          if (mode == 'menu') {
            final menu = tester.widget<DropdownButton<String>>(
              find.byType(DropdownButton<String>),
            );
            expect(
              menu.dropdownColor,
              dark ? const Color(0xFF1B252A) : Colors.white,
            );
          }
          await tester.runAsync(() async {
            final image =
                await (boundary.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            const out = String.fromEnvironment(
              'DALIL_SCREENSHOT_DIR',
              defaultValue: 'build/field-review',
            );
            final file = File(
              '$out/${dark ? 'dark' : 'light'}-${entry.key}-$mode.png',
            );
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        }
      }
    }
  });
}
