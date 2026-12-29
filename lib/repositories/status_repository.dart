import '../models/media_item.dart';
import '../models/status_source.dart';
import '../services/native_bridge.dart';

/// Read-only access to statuses, through folders the user has granted.
class StatusRepository {
  const StatusRepository(this._bridge);
  final NativeBridge _bridge;

  Future<SourceInfo> info(StatusSource source) async =>
      SourceInfo.fromMap(await _bridge.map('sourceInfo', {'source': source.name}));

  Future<List<MediaItem>> list(StatusSource source) async => [
    for (final row in await _bridge.maps('listStatuses', {'source': source.name})) MediaItem.fromMap(row),
  ];

  /// Opens Android's folder picker. Returns false if the user backed out.
  Future<bool> pickFolder(StatusSource source, {bool visibleParent = false}) async =>
      await _bridge.call<bool>('pickFolder', {'source': source.name, 'visibleParent': visibleParent}) ??
      false;

  Future<void> forgetFolder(StatusSource source) =>
      _bridge.call<void>('forgetFolder', {'source': source.name});

  Future<void> openWhatsApp(StatusSource source) =>
      _bridge.call<void>('openWhatsApp', {'source': source.name});
}
