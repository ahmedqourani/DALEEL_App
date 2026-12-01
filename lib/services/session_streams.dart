import 'dart:async';

class SessionStreams {
  SessionStreams._();
  static final instance = SessionStreams._();

  String? _uid;
  int _generation = 0;
  final Set<Future<void> Function()> _listeners = {};

  void activate(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _generation++;
    for (final cancel in _listeners.toList()) {
      unawaited(cancel());
    }
  }

  Future<void> stop() async {
    _uid = null;
    _generation++;
    await Future.wait(_listeners.toList().map((cancel) => cancel()));
  }

  static Stream<T> value<T>(T value) => Stream<T>.multi((controller) {
    controller.add(value);
    controller.close();
  }, isBroadcast: true);

  Stream<T> bind<T>(Stream<T> Function() source, {String? ownerUid}) {
    final generation = _generation;
    final uid = _uid;
    return Stream<T>.multi((controller) {
      StreamSubscription<T>? subscription;
      Future<void>? cancelling;
      var stopped = false;
      bool active() =>
          !stopped &&
          uid != null &&
          generation == _generation &&
          uid == _uid &&
          (ownerUid == null || ownerUid == uid);

      Future<void> cancel() {
        return cancelling ??= () async {
          stopped = true;
          _listeners.remove(cancel);
          await subscription?.cancel();
          controller.close();
        }();
      }

      controller.onCancel = cancel;
      if (!active()) {
        controller.close();
        return;
      }
      _listeners.add(cancel);
      try {
        subscription = source().listen(
          (value) {
            if (active()) controller.add(value);
          },
          onError: (Object error, StackTrace stack) {
            if (active()) controller.addError(error, stack);
          },
          onDone: () => unawaited(cancel()),
        );
        controller.onPause = () => subscription?.pause();
        controller.onResume = () => subscription?.resume();
      } catch (error, stack) {
        if (active()) controller.addError(error, stack);
        unawaited(cancel());
      }
    }, isBroadcast: true);
  }
}
