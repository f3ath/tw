import 'dart:async';

/// An in-memory cache for strings with explicit deletion by key or tag.
final class MemoryCache {
  final _entries = <String, _Entry>{};
  final _keysByTag = <String, Set<String>>{};

  /// Returns a cached value, or calls [load] on a miss if it is supplied.
  ///
  /// Concurrent read-through calls for a key share the first load and its tags.
  /// A read without a loader returns null while the key is loading. A null
  /// result or a loader error leaves the key available for retry.
  ///
  /// Supplied [tags] must exactly match those of a cached value or a load
  /// being joined, otherwise the future fails with a [StateError]. Omitted tags
  /// skip validation and default to the empty set when starting a load.
  Future<String?> read(String key, {Future<String?> Function()? load, Set<String>? tags}) async {
    switch (_entries[key]) {
      case _ReadyEntry(:final data, tags: final storedTags):
        _validateTags(key, storedTags, tags);
        return data;
      case _LoadingEntry(:final result, tags: final storedTags) when load != null:
        _validateTags(key, storedTags, tags);
        return result;
      default:
        if (load == null) return null;
        final result = Completer<String?>();
        final pending = _LoadingEntry(Set.unmodifiable(tags ?? const <String>{}), result.future);
        _replace(key, pending);
        result.complete(_finishLoad(key, pending, load));
        return result.future;
    }
  }

  /// Stores [data] and replaces any tags or pending load for [key].
  void write(String key, String data, {Set<String> tags = const {}}) {
    _replace(key, _ReadyEntry(Set.unmodifiable(tags), data));
  }

  /// Removes [key] and detaches any pending load for it.
  ///
  /// Callers waiting on a detached load still receive its original result.
  void delete(String key) {
    final entry = _entries.remove(key);
    if (entry == null) return;
    for (final tag in entry.tags) {
      final keys = _keysByTag[tag]!;
      keys.remove(key);
      if (keys.isEmpty) _keysByTag.remove(tag);
    }
  }

  /// Deletes all stored entries and detaches all pending loads with [tag].
  void deleteByTag(String tag) {
    final keys = _keysByTag[tag];
    if (keys == null) return;
    for (final key in keys.toList()) {
      delete(key);
    }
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

  Future<String?> _finishLoad(
    String key,
    _LoadingEntry pending,
    Future<String?> Function() load,
  ) async {
    try {
      final data = await load();
      if (data != null && identical(_entries[key], pending)) {
        _entries[key] = _ReadyEntry(pending.tags, data);
      }
      return data;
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
  new(super.tags, this.data);

  final String data;
}

final class _LoadingEntry extends _Entry {
  new(super.tags, this.result);

  final Future<String?> result;
}
