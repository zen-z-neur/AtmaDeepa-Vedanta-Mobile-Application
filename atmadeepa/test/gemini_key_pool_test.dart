import 'package:flutter_test/flutter_test.dart';
import 'package:atmadeepa/services/gemini_key_pool.dart';

void main() {
  group('GeminiKeyPool in Flutter', () {
    test(
      'initializes with default managed keys and rotates in round-robin',
      () {
        final pool = GeminiKeyPool(initialKeys: ['key_A', 'key_B', 'key_C']);
        expect(pool.keyCount, 3);
        expect(pool.getNextKey(), 'key_A');
        expect(pool.getNextKey(), 'key_B');
        expect(pool.getNextKey(), 'key_C');
        expect(pool.getNextKey(), 'key_A');
      },
    );

    test(
      'automatically skips keys in cooldown and chooses next active key',
      () {
        final pool = GeminiKeyPool(initialKeys: ['key_1', 'key_2', 'key_3']);

        // Key 1 hits a 429 or 503 limit
        pool.markRateLimited('key_1', const Duration(seconds: 60));
        expect(pool.isInCooldown('key_1'), isTrue);

        // Next requests must bypass key_1 and rotate between key_2 and key_3
        expect(pool.getNextKey(), 'key_2');
        expect(pool.getNextKey(), 'key_3');
        expect(pool.getNextKey(), 'key_2');
        expect(pool.getNextKey(), 'key_3');
      },
    );

    test('recovers key upon marked success', () {
      final pool = GeminiKeyPool(initialKeys: ['key_X', 'key_Y']);
      pool.markRateLimited('key_X', const Duration(seconds: 60));
      expect(pool.isInCooldown('key_X'), isTrue);

      pool.markSuccess('key_X');
      expect(pool.isInCooldown('key_X'), isFalse);
    });

    test(
      'singleton instance initializes and supports setting runtime keys',
      () {
        final pool = GeminiKeyPool(initialKeys: ['k1', 'k2', 'k3']);
        expect(pool.keyCount, 3);
        expect(pool.hasKeys, isTrue);

        pool.setKeys(['custom_1', 'custom_2']);
        expect(pool.keyCount, 2);
        expect(pool.getNextKey(), 'custom_1');
      },
    );
  });
}
