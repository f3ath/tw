import 'dart:async';

import 'package:shared/src/cache/cache.dart';

/// An in-memory cache with explicit invalidation.
final class MemoryCache implements Cache {
  final _entries = <String, _Entry>{};
  final _keysByTag = <String, Set<String>>{};

  @override
  Future<T> read<T>(String key, Future<T> Function() load, {Set<String>? tags}) async {
    final entry = _entries[key];
    if (entry != null) {
      _validateTags(key, entry.tags, tags);
      final value = switch (entry) {
        _ReadyEntry() => entry.value,
        _LoadingEntry() => await entry.result,
      };
      return value as T;
    }

    final result = Completer<T>();
    final pending = _LoadingEntry(Set.unmodifiable(tags ?? const <String>{}), result.future);
    _replace(key, pending);
    result.complete(_finishLoad(key, pending, load));
    return result.future;
  }

  @override
  void write<T>(String key, T value, {Set<String> tags = const {}}) {
    _replace(key, _ReadyEntry(Set.unmodifiable(tags), value));
  }

  @override
  void delete(String key) {
    final entry = _entries.remove(key);
    if (entry == null) return;
    for (final tag in entry.tags) {
      final keys = _keysByTag[tag]!;
      keys.remove(key);
      if (keys.isEmpty) _keysByTag.remove(tag);
    }
  }

  @override
  void deleteByTag(String tag) {
    final keys = _keysByTag[tag];
    if (keys == null) return;
    for (final key in keys.toList()) {
      delete(key);
    }
  }

  @override
  void clear() {
    _entries.clear();
    _keysByTag.clear();
  }

  void _replace(String key, _Entry entry) {
    delete(key);
    _entries[key] = entry;
    for (final tag in entry.tags) {
      (_keysByTag[tag] ??= {}).add(key);
    }
  }

  void _validateTags(String key, Set<String> storedTags, Set<String>? tags) {
    if (tags == null) return;
    if (storedTags.length != tags.length || !storedTags.containsAll(tags)) {
      throw StateError('Supplied tags do not match the tags for cache key "$key".');
    }
  }

  Future<T> _finishLoad<T>(String key, _LoadingEntry pending, Future<T> Function() load) async {
    try {
      final value = await load();
      if (identical(_entries[key], pending)) {
        _entries[key] = _ReadyEntry(pending.tags, value);
      }
      return value;
    } finally {
      if (identical(_entries[key], pending)) delete(key);
    }
  }
}

sealed class _Entry {
  new(this.tags);

  final Set<String> tags;
}

final class _ReadyEntry extends _Entry {
  new(super.tags, this.value);

  final Object? value;
}

final class _LoadingEntry extends _Entry {
  new(super.tags, this.result);

  final Future<Object?> result;
}
