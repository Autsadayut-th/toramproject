import 'package:flutter_test/flutter_test.dart';
import 'package:toramonline/shared/debouncer.dart';

void main() {
  group('Debouncer', () {
    test('isPending is false initially', () {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 100));
      expect(debouncer.isPending, isFalse);
      debouncer.dispose();
    });

    test('isPending is true after call', () {
      final debouncer = Debouncer(delay: const Duration(seconds: 10));
      debouncer.call(() {});
      expect(debouncer.isPending, isTrue);
      debouncer.dispose();
    });

    test('isPending is false after dispose', () {
      final debouncer = Debouncer(delay: const Duration(seconds: 10));
      debouncer.call(() {});
      debouncer.dispose();
      expect(debouncer.isPending, isFalse);
    });

    test('fires callback after delay', () async {
      int counter = 0;
      final debouncer = Debouncer(delay: const Duration(milliseconds: 50));
      debouncer.call(() => counter++);
      expect(counter, 0);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(counter, 1);
      debouncer.dispose();
    });

    test('cancels previous call when called again', () async {
      int counter = 0;
      final debouncer = Debouncer(delay: const Duration(milliseconds: 50));
      debouncer.call(() => counter += 10);
      debouncer.call(() => counter += 1);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(counter, 1);
      debouncer.dispose();
    });

    test('dispose prevents pending callback from firing', () async {
      int counter = 0;
      final debouncer = Debouncer(delay: const Duration(milliseconds: 50));
      debouncer.call(() => counter++);
      debouncer.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(counter, 0);
    });
  });

  group('Throttler', () {
    test('first call always executes', () {
      int counter = 0;
      final throttler = Throttler(duration: const Duration(seconds: 10));
      final result = throttler.call(() => counter++);
      expect(result, isTrue);
      expect(counter, 1);
    });

    test('second call within duration is skipped', () {
      int counter = 0;
      final throttler = Throttler(duration: const Duration(seconds: 10));
      throttler.call(() => counter++);
      final result = throttler.call(() => counter++);
      expect(result, isFalse);
      expect(counter, 1);
    });

    test('reset allows next call to execute', () {
      int counter = 0;
      final throttler = Throttler(duration: const Duration(seconds: 10));
      throttler.call(() => counter++);
      throttler.reset();
      final result = throttler.call(() => counter++);
      expect(result, isTrue);
      expect(counter, 2);
    });

    test('call executes after duration elapses', () async {
      int counter = 0;
      final throttler = Throttler(duration: const Duration(milliseconds: 50));
      throttler.call(() => counter++);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final result = throttler.call(() => counter++);
      expect(result, isTrue);
      expect(counter, 2);
    });
  });
}
