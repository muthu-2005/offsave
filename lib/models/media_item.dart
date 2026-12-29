class MediaItem {
  const MediaItem({
    required this.uri,
    required this.name,
    required this.mimeType,
    required this.size,
    required this.modified,
  });

  factory MediaItem.fromMap(Map<Object?, Object?> map) => MediaItem(
    uri: map['uri']! as String,
    name: map['name']! as String,
    mimeType: map['mimeType']! as String,
    size: map['size']! as int,
    modified: DateTime.fromMillisecondsSinceEpoch(map['modified']! as int),
  );

  final String uri;
  final String name;
  final String mimeType;
  final int size;
  final DateTime modified;

  bool get isVideo => mimeType.startsWith('video/');

  /// Recognises a saved copy of a status without reading its content.
  String get fingerprint => '$name|$size';

  @override
  bool operator ==(Object other) =>
      other is MediaItem && other.uri == uri && other.modified == modified && other.size == size;

  @override
  int get hashCode => Object.hash(uri, modified, size);
}

class MediaMetadata {
  const MediaMetadata({this.width, this.height, this.duration});

  factory MediaMetadata.fromMap(Map<Object?, Object?> map) {
    final ms = map['durationMs'] as int?;
    return MediaMetadata(
      width: map['width'] as int?,
      height: map['height'] as int?,
      duration: ms == null ? null : Duration(milliseconds: ms),
    );
  }

  final int? width;
  final int? height;
  final Duration? duration;
}
