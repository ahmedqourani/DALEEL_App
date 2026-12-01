import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_app/services/session_streams.dart';

void main() {
  testWidgets('TabBarView can detach and reattach a retained stream', (tester) async {
    final sessions = SessionStreams.instance;
    sessions.activate('alice');
    addTearDown(sessions.stop);
    var opened = 0;
    var closed = 0;
    final controllers = <StreamController<int>>[];
    final outgoing = sessions.bind(() {
      opened++;
      final source = StreamController<int>(onCancel: () => closed++);
      controllers.add(source);
      return source.stream;
    }).map((value) => value.toString());
    var show = true;
    late StateSetter rebuild;
    await tester.pumpWidget(MaterialApp(home: StatefulBuilder(
      builder: (context, setState) {
        rebuild = setState;
        return DefaultTabController(length: 2, child: Scaffold(
          appBar: AppBar(bottom: const TabBar(tabs: [Tab(text: 'Incoming'), Tab(text: 'Outgoing')])),
          body: TabBarView(children: [
            const Text('Incoming requests'),
            show ? StreamBuilder<String>(stream: outgoing,
              builder: (_, snap) => Text(snap.data ?? 'Waiting')) : const Text('Detached'),
          ]),
        ));
      },
    )));
    await tester.tap(find.text('Outgoing'));
    await tester.pumpAndSettle();
    controllers.last.add(1);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    rebuild(() => show = false);
    await tester.pumpAndSettle();
    expect(closed, 1);
    rebuild(() => show = true);
    await tester.pumpAndSettle();
    controllers.last.add(2);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(opened, 2);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() => sessions.stop());
    expect(closed, 2);
    for (final controller in controllers) {
      await tester.runAsync(() => controller.close());
    }
  });
}
