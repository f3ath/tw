/// A cache with string keys and shared tags.
abstract interface class Cache {
  /// Returns a cached value, or calls [load] on a miss.
  /// A cached null counts as a hit and skips [load].
  ///
  /// If a cached or shared value is incompatible with [T], the read fails
  /// with a [TypeError] and leaves the entry intact.
  ///
  /// Concurrent read-through calls for a key share the first load and its tags.
  /// A loader error leaves the key available for retry.
  ///
  /// Supplied [tags] must exactly match those of a cached value or a load
  /// being joined, otherwise the future fails with a [StateError]. Omitted tags
  /// skip validation and default to the empty set when starting a load.
  Future<T> read<T>(String key, Future<T> Function() load, {Set<String>? tags});

  /// Stores [value] and replaces any tags or pending load for [key].
  void write<T>(String key, T value, {Set<String> tags = const {}});

  /// Removes [key] and detaches any pending load for it.
  ///
  /// Callers waiting on a detached load still receive its original result.
  void delete(String key);

  /// Deletes all stored entries and detaches all pending loads with [tag].
  void deleteByTag(String tag);

  /// Removes all entries and detaches pending loads across all key prefixes.
  void clear();
}
