import 'dart:async';

import 'package:shared/cache.dart';
import 'package:test/test.dart';

void main() {
  late Cache cache;
  setUp(() => cache = MemoryCache());

  Future<String> unexpectedLoad() async => fail('Unexpected loader call');
  Future<String> loadFresh() async => 'fresh';
  Future<String?> readNullable() => cache.read<String?>('key', unexpectedLoad);

  test('clear removes entries and detaches pending loads', () async {
    cache.write('stored', 'old', tags: {'group'});
    final value = Completer<String>();
    final pending = cache.read('loading', () => value.future);

    cache.clear();
    value.complete('old');

    expect(await pending, 'old');
    expect(await cache.read('stored', loadFresh), 'fresh');
    expect(await cache.read('loading', loadFresh), 'fresh');
  });

  group('stored entries', () {
    test('a stored null is a hit for a nullable reader', () async {
      cache.write('key', null);

      await expectLater(cache.read<String>('key', unexpectedLoad), throwsA(isA<TypeError>()));
      expect(await readNullable(), isNull);
    });

    test('stores different types and preserves a value after a mismatched read', () async {
      cache.write<int>('count', 2);
      cache.write('names', ['a', 'b']);

      await expectLater(cache.read<String>('count', unexpectedLoad), throwsA(isA<TypeError>()));
      expect(await cache.read<int>('count', () async => 0), 2);
      expect(await cache.read<List<String>>('names', () async => []), ['a', 'b']);
    });

    test('reads, replaces, and deletes a string value', () async {
      cache.write('key', '');
      expect(await cache.read('key', unexpectedLoad), '');
      cache.write('key', 'new');
      expect(await cache.read('key', unexpectedLoad), 'new');

      cache.delete('key');
      cache.delete('key');
      expect(await cache.read('key', loadFresh), 'fresh');
    });

    test('deleting by tag removes all matches and preserves other entries', () async {
      cache.write('first', 'one', tags: {'group', 'other'});
      cache.write('second', 'two', tags: {'group'});
      cache.write('third', 'three', tags: {'other'});

      cache.deleteByTag('group');
      cache.deleteByTag('group');

      expect(await cache.read('first', loadFresh), 'fresh');
      expect(await cache.read('second', loadFresh), 'fresh');
      expect(await cache.read('third', unexpectedLoad), 'three');

      cache.write('first', 'reused');
      cache.deleteByTag('other');
      expect(await cache.read('first', unexpectedLoad), 'reused');
      expect(await cache.read('third', loadFresh), 'fresh');
    });

    test('overwriting replaces tags and copies the supplied set', () async {
      cache.write('key', 'original', tags: {'old'});
      final tags = {'new'};
      cache.write('key', 'replacement', tags: tags);
      tags.add('later');

      cache.deleteByTag('old');
      cache.deleteByTag('later');
      expect(await cache.read('key', unexpectedLoad, tags: {'new'}), 'replacement');
      cache.deleteByTag('new');
      expect(await cache.read('key', loadFresh), 'fresh');
    });

    test('deleting a key clears its tag associations before reuse', () async {
      cache.write('key', 'old', tags: {'group'});
      cache.delete('key');
      cache.write('key', 'new');

      cache.deleteByTag('group');

      expect(await cache.read('key', unexpectedLoad), 'new');
    });

    group('tag validation', () {
      test('a hit accepts omitted tags or an exact match in any order', () async {
        cache.write('key', 'value', tags: {'a', 'b'});

        expect(await cache.read('key', unexpectedLoad), 'value');
        expect(await cache.read('key', unexpectedLoad, tags: {'b', 'a'}), 'value');

        cache.write('untagged', 'value');
        expect(await cache.read('untagged', unexpectedLoad, tags: {}), 'value');
      });

      test('a mismatch preserves the entry and never calls the loader', () async {
        cache.write('key', 'value', tags: {'a', 'b'});

        for (final tags in <Set<String>>[
          {},
          {'a'},
          {'a', 'b', 'c'},
          {'a', 'c'},
        ]) {
          await expectLater(cache.read('key', unexpectedLoad, tags: tags), throwsStateError);
        }

        expect(await cache.read('key', unexpectedLoad, tags: {'a', 'b'}), 'value');
      });
    });
  });

  group('read-through', () {
    test('shares and caches a null loader result', () async {
      final first = cache.read<Null>('key', () async => null);
      final joined = readNullable();

      expect(await first, isNull);
      expect(await joined, isNull);
      expect(await readNullable(), isNull);
    });

    test('checks each reader against the shared result type', () async {
      final Future<int> first = cache.read<int>('key', () async => 42);
      final joined = cache.read<String>('key', () async => 'other');

      await expectLater(joined, throwsA(isA<TypeError>()));
      expect(await first, 42);
      expect(await cache.read<int>('key', () async => 0), 42);
    });

    test('loads on a miss and caches data with a snapshot of the supplied tags', () async {
      final value = Completer<String>();
      final tags = {'group'};
      final read = cache.read('key', () => value.future, tags: tags);
      tags.clear();
      value.complete('loaded');

      expect(await read, 'loaded');
      expect(await cache.read('key', unexpectedLoad, tags: {'group'}), 'loaded');
      cache.deleteByTag('group');
      expect(await cache.read('key', loadFresh), 'fresh');
    });

    test('a loader error reaches its callers and permits retry', () async {
      final value = Completer<String>();
      final error = FormatException('load failed');
      final first = cache.read('key', () => value.future);
      final joined = cache.read('key', unexpectedLoad);

      final checks = [
        expectLater(first, throwsA(same(error))),
        expectLater(joined, throwsA(same(error))),
      ];
      value.completeError(error);
      await Future.wait(checks);

      expect(await cache.read('key', () async => 'retried'), 'retried');
    });

    group('overlapping operations', () {
      test('shares pending loads only when supplied tags match', () async {
        final value = Completer<String>();
        final first = cache.read('key', () => value.future, tags: {'a', 'b'});
        final joined = cache.read('key', unexpectedLoad, tags: {'b', 'a'});
        final omitted = cache.read('key', unexpectedLoad);

        await expectLater(cache.read('key', unexpectedLoad, tags: {}), throwsStateError);
        expect(await cache.read('other', () async => 'independent'), 'independent');
        value.complete('loaded');

        expect(await Future.wait([first, joined, omitted]), ['loaded', 'loaded', 'loaded']);
        expect(await cache.read('key', unexpectedLoad, tags: {'a', 'b'}), 'loaded');
      });

      test('a write takes precedence over a pending load', () async {
        final value = Completer<String>();
        final pending = cache.read('key', () => value.future, tags: {'old'});
        cache.write('key', 'written', tags: {'new'});
        cache.deleteByTag('old');
        value.complete('loaded');

        expect(await pending, 'loaded');
        expect(await cache.read('key', unexpectedLoad, tags: {'new'}), 'written');
      });

      test('a failed detached load reports its error and preserves the replacement', () async {
        final value = Completer<String>();
        final pending = cache.read('key', () => value.future);
        cache.write('key', 'replacement');

        final error = FormatException('load failed');
        final check = expectLater(pending, throwsA(same(error)));
        value.completeError(error);
        await check;

        expect(await cache.read('key', unexpectedLoad), 'replacement');
      });

      test('deleting a key detaches a pending load and lets a new one start', () async {
        final oldValue = Completer<String>();
        final oldRead = cache.read('key', () => oldValue.future);
        cache.delete('key');

        final newValue = Completer<String>();
        final newRead = cache.read('key', () => newValue.future);
        oldValue.complete('old');
        expect(await oldRead, 'old');
        final joined = cache.read('key', unexpectedLoad);

        newValue.complete('new');
        expect(await newRead, 'new');
        expect(await joined, 'new');
        expect(await cache.read('key', unexpectedLoad), 'new');
      });

      test('deleting a tag detaches a pending load along with stored entries', () async {
        cache.write('stored', 'value', tags: {'group'});
        final value = Completer<String>();
        final pending = cache.read('key', () => value.future, tags: {'group', 'old'});

        cache.deleteByTag('group');
        expect(await cache.read('stored', loadFresh), 'fresh');
        expect(await cache.read('key', loadFresh), 'fresh');
        cache.deleteByTag('old');

        value.complete('stale');
        expect(await pending, 'stale');
        expect(await cache.read('key', unexpectedLoad), 'fresh');
      });
    });
  });
}
