import 'package:equatable/equatable.dart';

/// A read result plus where it came from.
///
/// Repositories return this instead of a bare list so the UI can say "this is
/// from your last visit" honestly, rather than presenting stale cache as live
/// data. [cachedAt] is the moment the data was originally fetched, not read.
class DataSnapshot<T> extends Equatable {
  final T data;

  /// True when the network was unavailable and this came out of local storage.
  final bool isFromCache;

  final DateTime? cachedAt;

  const DataSnapshot({
    required this.data,
    this.isFromCache = false,
    this.cachedAt,
  });

  const DataSnapshot.fresh(this.data)
      : isFromCache = false,
        cachedAt = null;

  DataSnapshot<R> map<R>(R Function(T data) transform) => DataSnapshot<R>(
        data: transform(data),
        isFromCache: isFromCache,
        cachedAt: cachedAt,
      );

  @override
  List<Object?> get props => [data, isFromCache, cachedAt];
}
