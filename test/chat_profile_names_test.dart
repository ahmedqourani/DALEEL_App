import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:swap_app/core/theme/app_theme.dart';
import 'package:swap_app/features/chat/screens/chat_room_screen.dart';
import 'package:swap_app/features/chat/screens/chats_screen.dart';
import 'package:swap_app/features/chat/widgets/live_chat_peer.dart';
import 'package:swap_app/models/app_user.dart';
import 'package:swap_app/models/chat.dart';
import 'package:swap_app/providers/auth_provider.dart';
import 'package:swap_app/providers/misc_providers.dart';
import 'petrol_screens_test.dart' as demo;
import 'motion_batch_test.dart' as motion;

Chat conversation({String peer = 'other', Map<String, String>? names}) => Chat(
  id: 'rename-chat',
  requestId: '',
  participantIds: ['me', peer],
  participantNames: names ?? {'me': 'أنا', peer: 'هبه كمال'},
  lastMessage: 'تمام',
  lastMessageAt: DateTime(2026, 11, 22),
);
AppUser person(String name, {String id = 'other'}) =>
    AppUser(id: id, name: name, email: 'test@example.invalid');

class LiveProfiles extends demo.DemoProfile {
  final streams = <String, StreamController<AppUser?>>{};
  int watches = 0;
  int cancelled = 0;
  StreamController<AppUser?> source(String uid) => streams.putIfAbsent(
    uid,
    () => StreamController<AppUser?>.broadcast(onCancel: () => cancelled++),
  );
  @override
  Stream<AppUser?> watchUser(String uid) {
    watches++;
    return source(uid).stream;
  }

  Future<void> close() async {
    for (final s in streams.values) {
      await s.close();
    }
  }
}

class FixedChats extends demo.DemoChats {
  final Chat value;
  FixedChats(this.value);
  @override
  Stream<List<Chat>> watchMine(String uid) => Stream.value([value]);
}

Widget frame(
  Widget child,
  LiveProfiles profiles, {
  Chat? chat,
  GlobalKey? boundary,
  bool dark = false,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>(create: (_) => demo.DemoAuth()),
    ChangeNotifierProvider<ProfileProvider>.value(value: profiles),
    ChangeNotifierProvider<ChatProvider>(
      create: (_) => FixedChats(chat ?? conversation()),
    ),
  ],
  child: MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: dark ? AppTheme.dark : AppTheme.light,
    onGenerateRoute: (_) => MaterialPageRoute(
      settings: RouteSettings(arguments: chat ?? conversation()),
      builder: (_) => RepaintBoundary(key: boundary, child: child),
    ),
  ),
);
Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  await tester.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject() as RenderRepaintBoundary)
            .toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    const out = String.fromEnvironment(
      'DALIL_CHAT_RENAME_SCREENSHOT_DIR',
      defaultValue: 'build/chat-rename-review',
    );
    final dir = Directory(out)..createSync(recursive: true);
    await File(
      '${dir.path}/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(motion.fonts);
  test('peer IDs do not depend on stale/empty name maps', () {
    final c = conversation(names: {});
    expect(c.peerIdFor('me'), 'other');
    expect(c.peerSavedNameFor('me'), '');
    expect(c.peerIdFor(''), isNull);
    expect(conversation(names: {'me': 'أنا'}).peerSavedNameFor('me'), '');
  });
  testWidgets(
    'chat list updates on live profile rename without a chat rewrite',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final profiles = LiveProfiles();
      final key = GlobalKey();
      await tester.pumpWidget(
        frame(const ChatsScreen(), profiles, boundary: key),
      );
      await tester.pumpAndSettle();
      expect(find.text('هبه كمال'), findsOneWidget);
      await capture(tester, key, 'list-saved-name-before-profile');
      profiles.source('other').add(person('أحمد كمال'));
      await tester.pumpAndSettle();
      expect(find.text('أحمد كمال'), findsOneWidget);
      expect(find.text('هبه كمال'), findsNothing);
      expect(profiles.watches, 1);
      await capture(tester, key, 'list-current-name');
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(profiles.close);
      expect(profiles.cancelled, 1);
    },
  );
  testWidgets(
    'room header preserves live rename behavior with empty legacy names',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final profiles = LiveProfiles();
      final key = GlobalKey();
      await tester.pumpWidget(
        frame(
          const ChatRoomScreen(),
          profiles,
          chat: conversation(names: {}),
          boundary: key,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('مستخدم'), findsOneWidget);
      profiles.source('other').add(person('أحمد كمال'));
      await tester.pumpAndSettle();
      expect(find.text('أحمد كمال'), findsOneWidget);
      profiles.source('other').add(person('أحمد الجديد'));
      await tester.pumpAndSettle();
      expect(find.text('أحمد الجديد'), findsOneWidget);
      expect(find.text('أحمد كمال'), findsNothing);
      await capture(tester, key, 'header-current-name');
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(profiles.close);
    },
  );
  testWidgets(
    'same peer rebuild reuses listener and peer switch clears old identity',
    (tester) async {
      final profiles = LiveProfiles();
      final selected = ValueNotifier(conversation());
      final subject = ValueListenableBuilder<Chat>(
        valueListenable: selected,
        builder: (_, chat, child) => Scaffold(
          body: LiveChatPeer(
            chat: chat,
            viewerUid: 'me',
            builder: (_, name, photo) => Text(name),
          ),
        ),
      );
      await tester.pumpWidget(frame(subject, profiles));
      await tester.pumpAndSettle();
      profiles.source('other').add(person('الاسم الحالي'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(frame(subject, profiles, dark: true));
      await tester.pumpAndSettle();
      expect(profiles.watches, 1);
      expect(find.text('الاسم الحالي'), findsOneWidget);
      selected.value = conversation(peer: 'second', names: {});
      await tester.pumpAndSettle();
      expect(find.text('الاسم الحالي'), findsNothing);
      expect(find.text('مستخدم'), findsOneWidget);
      profiles.source('second').add(person('الطرف الثاني', id: 'second'));
      await tester.pumpAndSettle();
      expect(find.text('الطرف الثاني'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(profiles.close);
    },
  );
  testWidgets(
    'profile errors, missing profiles and blank names safely use saved fallback',
    (tester) async {
      final profiles = LiveProfiles();
      await tester.pumpWidget(
        frame(
          Scaffold(
            body: LiveChatPeer(
              chat: conversation(),
              viewerUid: 'me',
              builder: (_, name, photo) => Text(name),
            ),
          ),
          profiles,
        ),
      );
      await tester.pumpAndSettle();
      profiles.source('other').addError(StateError('offline'));
      await tester.pumpAndSettle();
      expect(find.text('هبه كمال'), findsOneWidget);
      expect(tester.takeException(), isNull);
      for (final value in [
        null,
        person('   '),
        person('اسم حساب مختلف', id: 'wrong'),
      ]) {
        profiles.source('other').add(value);
        await tester.pumpAndSettle();
        expect(find.text('هبه كمال'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(profiles.close);
    },
  );
  testWidgets('no authenticated viewer makes no profile read', (tester) async {
    final profiles = LiveProfiles();
    await tester.pumpWidget(
      frame(
        Scaffold(
          body: LiveChatPeer(
            chat: conversation(),
            viewerUid: '',
            builder: (_, name, photo) => Text(name),
          ),
        ),
        profiles,
      ),
    );
    await tester.pumpAndSettle();
    expect(profiles.watches, 0);
    expect(find.text('مستخدم'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(profiles.close);
  });
}
