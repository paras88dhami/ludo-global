/// Keeps reward mutations synchronous in memory and serializes persistence.
/// A storage failure must not block a match transition or discard a reward
/// for the current session.
class AdFreeMatchCredits {
  int _count = 0;
  Future<void> _writes = Future<void>.value();
  Future<void> Function(int)? _save;

  int get count => _count;

  void restore(int count, Future<void> Function(int) save) {
    _count = count < 0 ? 0 : count;
    _save = save;
  }

  Future<void> grant() {
    _count++;
    return _persist();
  }

  bool consume() {
    if (_count == 0) {
      return false;
    }
    _count--;
    _persist();
    return true;
  }

  Future<void> _persist() {
    final int snapshot = _count;
    _writes = _writes.then((_) async {
      try {
        await _save?.call(snapshot);
      } catch (_) {
        // The in-memory credit remains authoritative for this session.
      }
    });
    return _writes;
  }
}
