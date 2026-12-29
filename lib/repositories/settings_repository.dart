import '../models/status_source.dart';
import '../services/native_bridge.dart';

class SettingsRepository {
  const SettingsRepository(this._bridge);
  final NativeBridge _bridge;

  Future<({StatusSource source, bool setupDone})> load() async {
    final map = await _bridge.map('getSettings');
    return (source: StatusSource.fromId(map['activeSource'] as String?), setupDone: map['setupDone'] == true);
  }

  Future<void> setActiveSource(StatusSource source) =>
      _bridge.call<void>('setActiveSource', {'source': source.name});

  Future<void> markSetupDone() => _bridge.call<void>('setSetupDone');

  Future<String> appVersion() async => await _bridge.call<String>('appVersion') ?? '';
}
