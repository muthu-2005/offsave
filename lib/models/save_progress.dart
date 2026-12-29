import 'media_item.dart';

/// Running state of one save operation, for one file or many.
class SaveProgress {
  const SaveProgress({
    required this.total,
    this.saved = 0,
    this.duplicates = 0,
    this.failures = const {},
    this.cancelled = false,
    this.finished = false,
  });

  final int total;
  final int saved;
  final int duplicates;

  /// Each file that failed, with a message ready to show.
  final Map<MediaItem, String> failures;
  final bool cancelled;
  final bool finished;

  int get done => saved + duplicates + failures.length;

  SaveProgress copyWith({
    int? saved,
    int? duplicates,
    Map<MediaItem, String>? failures,
    bool? cancelled,
    bool? finished,
  }) => SaveProgress(
    total: total,
    saved: saved ?? this.saved,
    duplicates: duplicates ?? this.duplicates,
    failures: failures ?? this.failures,
    cancelled: cancelled ?? this.cancelled,
    finished: finished ?? this.finished,
  );
}

class StorageInfo {
  const StorageInfo({required this.free, required this.total});
  final int free;
  final int total;
}
