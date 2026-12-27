import 'package:shared/src/cache/cache.dart';

/// Prepends the supplied prefix verbatim to keys. Tags are shared across prefixes.
final class PrefixedCache implements Cache {
  const new(this._cache, this._prefix);

  final Cache _cache;
  final String _prefix;

  String _key(String key) => '$_prefix$key';

  @override
  Future<T> read<T>(String key, Future<T> Function() load, {Set<String>? tags}) =>
      _cache.read<T>(_key(key), load, tags: tags);

  @override
  void write<T>(String key, T value, {Set<String> tags = const {}}) =>
      _cache.write<T>(_key(key), value, tags: tags);

  @override
  void delete(String key) => _cache.delete(_key(key));

  @override
  void deleteByTag(String tag) => _cache.deleteByTag(tag);

  @override
  void clear() => _cache.clear();
}
