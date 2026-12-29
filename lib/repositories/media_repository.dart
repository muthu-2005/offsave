import 'dart:typed_data';

import '../models/media_item.dart';
import '../services/native_bridge.dart';

/// Decoded previews and metadata. Kept in memory only.
class MediaRepository {
  MediaRepository(this._bridge);
  final NativeBridge _bridge;
  final _metadata = <MediaItem, Future<MediaMetadata>>{};

  Future<Uint8List> image(MediaItem item, int edge) async {
    final bytes = await _bridge.call<Uint8List>('readImage', {
      'uri': item.uri,
      'video': item.isVideo,
      'edge': edge,
    });
    return bytes ?? (throw const NativeFailure('UNREADABLE'));
  }

  Future<MediaMetadata> metadata(MediaItem item) => _metadata[item] ??= _readMetadata(item);

  Future<MediaMetadata> _readMetadata(MediaItem item) async {
    try {
      return MediaMetadata.fromMap(
        await _bridge.map('readMetadata', {'uri': item.uri, 'video': item.isVideo}),
      );
    } on NativeFailure {
      // Metadata is decoration: a file without it is still listed and saveable.
      return const MediaMetadata();
    }
  }
}
