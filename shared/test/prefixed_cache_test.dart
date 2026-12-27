import 'package:shared/cache.dart';
import 'package:test/test.dart';

void main() {
  late Cache cache;
  late Cache prefixed;

  setUp(() {
    cache = MemoryCache();
    prefixed = PrefixedCache(cache, 'garage:');
  });

  Future<String> fresh() async => 'fresh';

  test('clear resets the entire backing cache', () async {
    cache.write('key', 'original');
    prefixed.write('key', 'vehicle');

    prefixed.clear();

    expect(await cache.read('key', fresh), 'fresh');
    expect(await prefixed.read('key', fresh), 'fresh');
  });

  test('reads, writes and deletes only the prefixed key', () async {
    cache.write('key', 'original');
    prefixed.write('key', 'vehicle');

    expect(await cache.read('garage:key', fresh), 'vehicle');
    expect(await prefixed.read('key', fresh), 'vehicle');

    prefixed.delete('key');
    expect(await cache.read('garage:key', fresh), 'fresh');
    expect(await cache.read('key', fresh), 'original');
  });

  test('loads under the prefixed key with the original tags', () async {
    await prefixed.read<String?>('key', () async => null, tags: {'group'});

    expect(await cache.read<String?>('garage:key', fresh, tags: {'group'}), isNull);
  });

  test('tag deletion reaches matching entries across prefixes', () async {
    final other = PrefixedCache(cache, 'other:');
    prefixed.write('key', 'vehicle', tags: {'group'});
    cache.write('other:key', 'other', tags: {'group'});

    prefixed.deleteByTag('group');

    expect(await prefixed.read('key', fresh), 'fresh');
    expect(await other.read('key', fresh), 'fresh');
  });
}
