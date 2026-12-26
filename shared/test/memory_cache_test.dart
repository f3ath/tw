import 'dart:async';

import 'package:shared/memory_cache.dart';
import 'package:test/test.dart';

void main() {
  group('stored entries', () {
    late MemoryCache cache;
    setUp(() => cache = MemoryCache());

    test('reads, replaces, and deletes a string value', () async {
      expect(await cache.read('key'), isNull);

      cache.write('key', '');
      expect(await cache.read('key'), '');
      cache.write('key', 'new');
      expect(await cache.read('key'), 'new');

      cache.delete('key');
      cache.delete('key');
      expect(await cache.read('key'), isNull);
    });

    test('deleting by tag removes all matches and preserves other entries', () async {
      cache.write('first', 'one', tags: {'group', 'other'});
      cache.write('second', 'two', tags: {'group'});
      cache.write('third', 'three', tags: {'other'});

      cache.deleteByTag('group');
      cache.deleteByTag('group');

      expect(await cache.read('first'), isNull);
      expect(await cache.read('second'), isNull);
      expect(await cache.read('third'), 'three');

      cache.write('first', 'reused');
      cache.deleteByTag('other');
      expect(await cache.read('first'), 'reused');
      expect(await cache.read('third'), isNull);
    });

    test('overwriting replaces tags and copies the supplied set', () async {
      cache.write('key', 'original', tags: {'old'});
      final tags = {'new'};
      cache.write('key', 'replacement', tags: tags);
      tags.add('later');

      cache.deleteByTag('old');
      cache.deleteByTag('later');
      expect(await cache.read('key', tags: {'new'}), 'replacement');
      cache.deleteByTag('new');
      expect(await cache.read('key'), isNull);
    });

    test('deleting a key clears its tag associations before reuse', () async {
      cache.write('key', 'old', tags: {'group'});
      cache.delete('key');
      cache.write('key', 'new');

      cache.deleteByTag('group');

      expect(await cache.read('key'), 'new');
    });

    group('tag validation', () {
      test('a hit accepts omitted tags or an exact match in any order', () async {
        cache.write('key', 'value', tags: {'a', 'b'});

        expect(await cache.read('key'), 'value');
        expect(await cache.read('key', tags: {'b', 'a'}), 'value');

        cache.write('untagged', 'value');
        expect(await cache.read('untagged', tags: {}), 'value');
      });

      test('a mismatch preserves the entry and never calls the loader', () async {
        cache.write('key', 'value', tags: {'a', 'b'});

        for (final tags in <Set<String>>[
          {},
          {'a'},
          {'a', 'b', 'c'},
          {'a', 'c'},
        ]) {
          await expectLater(
            cache.read('key', tags: tags, load: () async => fail('Loader called on a hit')),
            throwsStateError,
          );
        }

        expect(await cache.read('key', tags: {'a', 'b'}), 'value');
      });
    });
  });
  group('read-through', () {
    late MemoryCache cache;
    setUp(() => cache = MemoryCache());

    test('loads on a miss and caches data with a snapshot of the supplied tags', () async {
      final value = Completer<String?>();
      final tags = {'group'};
      final read = cache.read('key', tags: tags, load: () => value.future);
      tags.clear();
      value.complete('loaded');

      expect(await read, 'loaded');
      expect(
        await cache.read('key', tags: {'group'}, load: () async => fail('Loader called on a hit')),
        'loaded',
      );
      cache.deleteByTag('group');
      expect(await cache.read('key'), isNull);
    });

    test('a null result allows a subsequent load with different tags', () async {
      expect(await cache.read('key', tags: {'old'}, load: () async => null), isNull);
      expect(await cache.read('key', load: () async => 'retried'), 'retried');
      cache.deleteByTag('old');
      expect(await cache.read('key', tags: {}), 'retried');
    });

    test('a loader error reaches its callers and permits retry', () async {
      final value = Completer<String?>();
      final error = FormatException('load failed');
      final first = cache.read('key', load: () => value.future);
      final joined = cache.read('key', load: () async => fail('Second loader was called'));

      final checks = [
        expectLater(first, throwsA(same(error))),
        expectLater(joined, throwsA(same(error))),
      ];
      value.completeError(error);
      await Future.wait(checks);

      expect(await cache.read('key', load: () async => 'retried'), 'retried');
    });

    group('overlapping operations', () {
      test('shares pending loads only when supplied tags match', () async {
        final value = Completer<String?>();
        final first = cache.read('key', tags: {'a', 'b'}, load: () => value.future);
        final joined = cache.read(
          'key',
          tags: {'b', 'a'},
          load: () async => fail('Second loader ran'),
        );
        final omitted = cache.read('key', load: () async => fail('Third loader ran'));

        await expectLater(
          cache.read('key', tags: {}, load: () async => fail('Mismatched loader ran')),
          throwsStateError,
        );
        expect(await cache.read('key'), isNull);
        expect(await cache.read('other', load: () async => 'independent'), 'independent');
        value.complete('loaded');

        expect(await Future.wait([first, joined, omitted]), ['loaded', 'loaded', 'loaded']);
        expect(await cache.read('key', tags: {'a', 'b'}), 'loaded');
      });

      test('a write takes precedence over a pending load', () async {
        final value = Completer<String?>();
        final pending = cache.read('key', tags: {'old'}, load: () => value.future);
        cache.write('key', 'written', tags: {'new'});
        cache.deleteByTag('old');
        value.complete('loaded');

        expect(await pending, 'loaded');
        expect(await cache.read('key', tags: {'new'}), 'written');
      });

      test('a failed detached load reports its error and preserves the replacement', () async {
        final value = Completer<String?>();
        final pending = cache.read('key', load: () => value.future);
        cache.write('key', 'replacement');

        final error = FormatException('load failed');
        final check = expectLater(pending, throwsA(same(error)));
        value.completeError(error);
        await check;

        expect(await cache.read('key'), 'replacement');
      });

      test('deleting a key detaches a pending load and lets a new one start', () async {
        final oldValue = Completer<String?>();
        final oldRead = cache.read('key', load: () => oldValue.future);
        cache.delete('key');

        final newValue = Completer<String?>();
        final newRead = cache.read('key', load: () => newValue.future);
        oldValue.complete('old');
        expect(await oldRead, 'old');
        expect(await cache.read('key'), isNull);

        newValue.complete('new');
        expect(await newRead, 'new');
        expect(await cache.read('key'), 'new');
      });

      test('deleting a tag detaches a pending load along with stored entries', () async {
        cache.write('stored', 'value', tags: {'group'});
        final value = Completer<String?>();
        final pending = cache.read('key', tags: {'group', 'old'}, load: () => value.future);

        cache.deleteByTag('group');
        expect(await cache.read('stored'), isNull);
        expect(await cache.read('key', load: () async => 'fresh'), 'fresh');
        cache.deleteByTag('old');

        value.complete('stale');
        expect(await pending, 'stale');
        expect(await cache.read('key'), 'fresh');
      });
    });
  });
}
