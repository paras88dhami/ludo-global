/// Prevents overlapping banner loads, stale callbacks and unlimited retries.
class BannerRequestGate {
  int _generation = 0;
  int _failures = 0;
  bool _pending = false;
  bool _loaded = false;

  bool get canBegin => !_pending && !_loaded && _failures < 2;

  int? begin() {
    if (!canBegin) {
      return null;
    }
    _pending = true;
    return ++_generation;
  }

  bool isPending(int generation) {
    return _pending && generation == _generation;
  }

  bool succeed(int generation) {
    if (!isPending(generation)) {
      return false;
    }
    _pending = false;
    _loaded = true;
    return true;
  }

  bool fail(int generation) {
    if (!isPending(generation)) {
      return false;
    }
    _pending = false;
    _failures++;
    return true;
  }

  void reset() {
    _generation++;
    _pending = false;
    _loaded = false;
    _failures = 0;
  }
}
