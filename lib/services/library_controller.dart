import 'package:flutter/foundation.dart';

import '../models/media_item.dart';
import '../models/save_progress.dart';
import '../models/status_source.dart';
import '../repositories/media_repository.dart';
import '../repositories/saved_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/status_repository.dart';
import '../utils/messages.dart';
import 'native_bridge.dart';

/// App state shared by every screen. Holds no widgets and does no storage work itself.
class LibraryController extends ChangeNotifier {
  LibraryController([NativeBridge bridge = const NativeBridge()])
    : _statusRepo = StatusRepository(bridge),
      _savedRepo = SavedRepository(bridge),
      _settingsRepo = SettingsRepository(bridge),
      media = MediaRepository(bridge);

  final StatusRepository _statusRepo;
  final SavedRepository _savedRepo;
  final SettingsRepository _settingsRepo;
  final MediaRepository media;

  StatusSource source = StatusSource.personal;
  SourceHealth health = SourceHealth.loading;
  Map<StatusSource, SourceInfo> sources = const {};
  List<MediaItem> images = const [];
  List<MediaItem> videos = const [];
  List<MediaItem> recent = const [];
  List<MediaItem> saved = const [];
  StorageInfo? storage;
  String version = '';
  bool setupDone = false;
  DateTime? lastRefreshed;

  /// Statuses known to have a saved copy, by [MediaItem.fingerprint].
  Set<String> _savedFingerprints = const {};

  /// Statuses saved this session whose copy may carry another name.
  final _savedUris = <String>{};
  int _generation = 0;

  bool isSaved(MediaItem item) =>
      _savedFingerprints.contains(item.fingerprint) || _savedUris.contains(item.uri);

  int get savedBytes => saved.fold(0, (sum, item) => sum + item.size);

  Future<void> start() async {
    final settings = await _settingsRepo.load();
    source = settings.source;
    setupDone = settings.setupDone;
    version = await _settingsRepo.appVersion();
    await refresh();
  }

  /// Re-reads everything from the device. A newer call supersedes one still running.
  Future<void> refresh() async {
    final generation = ++_generation;
    final infos = {for (final s in StatusSource.values) s: await _statusRepo.info(s)};

    var nextHealth = SourceHealth.ready;
    var items = const <MediaItem>[];
    try {
      items = await _statusRepo.list(source);
    } on NativeFailure catch (e) {
      nextHealth = switch (e.code) {
        'NOT_CONFIGURED' => SourceHealth.notConfigured,
        'PERMISSION_LOST' => SourceHealth.permissionLost,
        'FOLDER_MISSING' => SourceHealth.folderMissing,
        _ => SourceHealth.unavailable,
      };
    }
    final savedItems = await _loadSaved();
    if (generation != _generation) return;

    sources = infos;
    health = nextHealth;
    images = [
      for (final i in items)
        if (!i.isVideo) i,
    ];
    videos = [
      for (final i in items)
        if (i.isVideo) i,
    ];
    recent = items.take(12).toList();
    _applySaved(savedItems);
    lastRefreshed = DateTime.now();
    notifyListeners();
  }

  Future<void> selectSource(StatusSource next) async {
    if (next == source) return;
    source = next;
    health = SourceHealth.loading;
    images = videos = recent = const [];
    notifyListeners();
    await _settingsRepo.setActiveSource(next);
    await refresh();
  }

  /// Returns false if the user cancelled; throws [NativeFailure] if the folder is unsuitable.
  Future<bool> chooseFolder(StatusSource target, {bool visibleParent = false}) async {
    if (!await _statusRepo.pickFolder(target, visibleParent: visibleParent)) return false;
    if (target == source) {
      await refresh();
    } else {
      await selectSource(target);
    }
    return true;
  }

  Future<void> forgetFolder(StatusSource target) async {
    await _statusRepo.forgetFolder(target);
    await refresh();
  }

  Future<void> openWhatsApp(StatusSource target) => _statusRepo.openWhatsApp(target);

  Future<void> finishSetup() async {
    setupDone = true;
    await _settingsRepo.markSetupDone();
    notifyListeners();
  }

  /// Saves [items] one at a time, publishing to [progress]. One failure does not stop the rest.
  Future<SaveProgress> save(
    List<MediaItem> items, {
    ValueNotifier<SaveProgress>? progress,
    bool Function()? isCancelled,
  }) async {
    var state = SaveProgress(total: items.length);
    for (final item in items) {
      if (isCancelled?.call() ?? false) {
        state = state.copyWith(cancelled: true);
        break;
      }
      try {
        final isNew = await _savedRepo.save(item);
        _savedUris.add(item.uri);
        state = isNew
            ? state.copyWith(saved: state.saved + 1)
            : state.copyWith(duplicates: state.duplicates + 1);
      } on NativeFailure catch (e) {
        state = state.copyWith(failures: {...state.failures, item: messageFor(e)});
      }
      progress?.value = state;
    }
    _applySaved(await _loadSaved());
    notifyListeners();
    state = state.copyWith(finished: true);
    progress?.value = state;
    return state;
  }

  /// Deletes saved copies and returns how many could not be removed.
  Future<int> deleteSaved(List<MediaItem> items) async {
    var failed = 0;
    for (final item in items) {
      try {
        if (!await _savedRepo.delete(item)) failed++;
      } on NativeFailure {
        failed++;
      }
    }
    // Copies saved under another name are no longer certain to exist.
    _savedUris.clear();
    _applySaved(await _loadSaved());
    notifyListeners();
    return failed;
  }

  Future<void> share(List<MediaItem> items) => _savedRepo.share(items);

  Future<void> openWith(MediaItem item) => _savedRepo.openWith(item);

  Future<(List<MediaItem>, StorageInfo)> _loadSaved() async =>
      (await _savedRepo.list(), await _savedRepo.storage());

  void _applySaved((List<MediaItem>, StorageInfo) result) {
    saved = result.$1;
    storage = result.$2;
    _savedFingerprints = {for (final i in saved) i.fingerprint};
  }
}
