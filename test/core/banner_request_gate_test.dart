import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_global/core/ads/banner_request_gate.dart';

void main() {
  test('only one request can be pending', () {
    final gate = BannerRequestGate();
    final generation = gate.begin()!;
    expect(gate.begin(), isNull);
    expect(gate.isPending(generation), isTrue);
    expect(gate.succeed(generation), isTrue);
    expect(gate.begin(), isNull);
  });

  test('early failure releases request and allows one retry', () {
    final gate = BannerRequestGate();
    final first = gate.begin()!;
    expect(gate.fail(first), isTrue);
    final retry = gate.begin()!;
    expect(retry, isNot(first));
    expect(gate.fail(retry), isTrue);
    expect(gate.canBegin, isFalse);
    expect(gate.begin(), isNull);
  });

  test('stale callbacks cannot release or complete a newer request', () {
    final gate = BannerRequestGate();
    final first = gate.begin()!;
    gate.reset();
    final second = gate.begin()!;
    expect(gate.fail(first), isFalse);
    expect(gate.succeed(first), isFalse);
    expect(gate.isPending(second), isTrue);
    expect(gate.succeed(second), isTrue);
  });

  test('duplicate terminal callbacks do not consume retry budget', () {
    final gate = BannerRequestGate();
    final first = gate.begin()!;
    expect(gate.fail(first), isTrue);
    expect(gate.fail(first), isFalse);
    expect(gate.succeed(first), isFalse);
    expect(gate.begin(), isNotNull);
  });

  test('consent or width reset releases loaded and exhausted states', () {
    final gate = BannerRequestGate();
    expect(gate.succeed(gate.begin()!), isTrue);
    gate.reset();
    expect(gate.fail(gate.begin()!), isTrue);
    expect(gate.fail(gate.begin()!), isTrue);
    expect(gate.canBegin, isFalse);
    gate.reset();
    expect(gate.canBegin, isTrue);
    expect(gate.begin(), isNotNull);
  });
}
