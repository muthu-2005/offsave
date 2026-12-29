import '../models/media_item.dart';
import '../models/save_progress.dart';
import '../services/native_bridge.dart';

/// Copies in Downloads/Offsave.
class SavedRepository {
  const SavedRepository(this._bridge);
  final NativeBridge _bridge;

  /// Returns true if a new file was written, false if an identical copy already existed.
  Future<bool> save(MediaItem item) async {
    final result = await _bridge.map('saveMedia', {'uri': item.uri, 'name': item.name});
    return result['duplicate'] != true;
  }

  Future<List<MediaItem>> list() async => [
    for (final row in await _bridge.maps('listSaved')) MediaItem.fromMap(row),
  ];

  Future<bool> delete(MediaItem item) async =>
      await _bridge.call<bool>('deleteSaved', {'uri': item.uri}) ?? false;

  Future<void> share(List<MediaItem> items) {
    final videos = items.where((i) => i.isVideo).length;
    final type = items.length == 1
        ? items.single.mimeType
        : videos == 0
        ? 'image/*'
        : videos == items.length
        ? 'video/*'
        : '*/*';
    return _bridge.call<void>('share', {
      'uris': [for (final i in items) i.uri],
      'mimeType': type,
    });
  }

  Future<void> openWith(MediaItem item) =>
      _bridge.call<void>('openWith', {'uri': item.uri, 'mimeType': item.mimeType});

  Future<StorageInfo> storage() async {
    final map = await _bridge.map('storageInfo');
    return StorageInfo(free: map['free']! as int, total: map['total']! as int);
  }
}
