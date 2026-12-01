import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:swap_app/services/session_streams.dart';

void main() {
  final sessions = SessionStreams.instance;
  tearDown(() => sessions.stop());

  test('logout cancels listeners before returning', () async {
    var cancelled = false;
    final source = StreamController<int>(onCancel: () => cancelled = true);
    sessions.activate('alice');
    final values = <int>[];
    sessions.bind(() => source.stream).listen(values.add);
    source.add(1);
    await Future<void>.delayed(Duration.zero);
    await sessions.stop();
    expect(cancelled, isTrue);
    source.add(2);
    await Future<void>.delayed(Duration.zero);
    expect(values, [1]);
    await source.close();
  });

  test('old stream and private owner cannot enter a new session', () async {
    sessions.activate('alice');
    final old = sessions.bind(() => Stream.value(1));
    sessions.activate('bob');
    expect(await old.toList(), isEmpty);
    expect(await sessions.bind(() => Stream.value(2), ownerUid: 'alice').toList(), isEmpty);
    expect(await sessions.bind(() => Stream.value(3), ownerUid: 'bob').toList(), [3]);
  });

  test('signed-out streams never listen; same user can log in again', () async {
    await sessions.stop();
    expect(await sessions.bind(() => Stream.value(1)).toList(), isEmpty);
    sessions.activate('alice');
    expect(await sessions.bind(() => Stream.value(2)).toList(), [2]);
    await sessions.stop();
    sessions.activate('alice');
    expect(await sessions.bind(() => Stream.value(3)).toList(), [3]);
  });

  test('same mapped stream supports concurrent and later listeners', () async {
    sessions.activate('alice');
    var opened = 0;
    final stream = sessions.bind(() {
      opened++;
      return Stream.value(10);
    }).map((value) => value + 1);
    final results = await Future.wait([stream.toList(), stream.toList()]);
    expect(results, [[11], [11]]);
    expect(await stream.toList(), [11]);
    expect(opened, 3);
  });

  test('cancel one subscriber without stopping the other', () async {
    sessions.activate('alice');
    var closed = 0;
    final sources = <StreamController<int>>[];
    final stream = sessions.bind(() {
      final source = StreamController<int>(onCancel: () => closed++);
      sources.add(source);
      return source.stream;
    });
    final a = <int>[];
    final b = <int>[];
    final first = stream.listen(a.add);
    stream.listen(b.add);
    await first.cancel();
    sources[1].add(7);
    await Future<void>.delayed(Duration.zero);
    expect(a, isEmpty);
    expect(b, [7]);
    expect(closed, 1);
    await sessions.stop();
    expect(closed, 2);
    for (final source in sources) {
      await source.close();
    }
  });

  test('empty-ID fallback can be listened to repeatedly', () async {
    final stream = SessionStreams.value(const <int>[]);
    expect(await stream.first, isEmpty);
    expect(await stream.first, isEmpty);
  });

  test('real signed-in errors are not hidden', () async {
    sessions.activate('alice');
    await expectLater(sessions.bind(() => Stream<int>.error(StateError('failure'))),
        emitsError(isA<StateError>()));
  });
}
