/// Serializes hydration-triggered schedule rebuild requests.
class HydrationScheduler {
  HydrationScheduler._();
  static final HydrationScheduler instance = HydrationScheduler._();

  Future<void> Function()? _rebuildCallback;
  bool _running = false;
  bool _pending = false;

  void configure(Future<void> Function() callback) {
    _rebuildCallback = callback;
  }

  Future<void> rebuild() async {
    if (_running) {
      _pending = true;
      return;
    }
    _running = true;
    try {
      do {
        _pending = false;
        await _rebuildCallback?.call();
      } while (_pending);
    } catch (_) {
      // OS notification failures must never interrupt hydration logging/settings.
    } finally {
      _running = false;
    }
  }
}
