import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offsave/models/save_progress.dart';
import 'package:offsave/models/status_source.dart';
import 'package:offsave/services/library_controller.dart';
import 'package:offsave/utils/format.dart';

import 'fake_native.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeNative native;
  late LibraryController library;

  setUp(() {
    native = FakeNative();
    native.statuses['personal'] = [
      FakeNative.file('a.jpg'),
      FakeNative.file('b.mp4'),
      FakeNative.file('c.jpg'),
    ];
    native.statuses['business'] = [FakeNative.file('biz.mp4')];
    library = LibraryController();
  });

  test('splits statuses into images and videos', () async {
    await library.start();
    expect(library.health, SourceHealth.ready);
    expect(library.images.map((i) => i.name), ['a.jpg', 'c.jpg']);
    expect(library.videos.map((i) => i.name), ['b.mp4']);
  });

  test('switching source replaces the list and is remembered', () async {
    await library.start();
    await library.selectSource(StatusSource.business);
    expect(library.images, isEmpty);
    expect(library.videos.single.name, 'biz.mp4');
    expect(native.activeSource, 'business');
  });

  test('a slow refresh cannot overwrite a newer source', () async {
    await library.start();
    final stale = library.refresh();
    await library.selectSource(StatusSource.business);
    await stale;
    expect(library.videos.single.name, 'biz.mp4');
  });

  for (final (code, health) in [
    ('NOT_CONFIGURED', SourceHealth.notConfigured),
    ('PERMISSION_LOST', SourceHealth.permissionLost),
    ('FOLDER_MISSING', SourceHealth.folderMissing),
    ('UNEXPECTED', SourceHealth.unavailable),
  ]) {
    test('$code becomes $health', () async {
      native.listErrors['personal'] = code;
      await library.start();
      expect(library.health, health);
      expect(library.images, isEmpty);
    });
  }

  test('batch save counts new, duplicate and failed files, and carries on after a failure', () async {
    await library.start();
    await library.save([library.images.first]);
    native.saveErrors['b.mp4'] = 'NO_SPACE';
    final progress = ValueNotifier(const SaveProgress(total: 3));
    final steps = <int>[];
    progress.addListener(() => steps.add(progress.value.done));

    final result = await library.save(library.recent, progress: progress);

    expect((result.saved, result.duplicates, result.failures.length), (1, 1, 1));
    expect(result.failures.values.single, contains('Not enough free storage'));
    expect(steps, [1, 2, 3, 3]);
    expect(library.saved.length, 2);
    expect(library.images.every(library.isSaved), isTrue);
    expect(library.isSaved(library.videos.single), isFalse);
  });

  test('stopping a batch leaves the rest unsaved', () async {
    await library.start();
    var checks = 0;
    final result = await library.save(library.recent, isCancelled: () => checks++ == 1);
    expect(result.cancelled, isTrue);
    expect(result.done, 1);
  });

  test('deleting a copy clears its saved mark', () async {
    await library.start();
    await library.save([library.images.first]);
    expect(await library.deleteSaved(library.saved), 0);
    expect(library.saved, isEmpty);
    expect(library.isSaved(library.images.first), isFalse);
  });

  test('formatting', () {
    expect(formatBytes(900), '900 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(20 * 1024 * 1024), '20 MB');
    expect(formatDuration(const Duration(seconds: 65)), '1:05');
    expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
    final now = DateTime(2026, 3, 1, 0, 5);
    expect(formatWhen(DateTime(2026, 2, 28, 23, 59), now: now), 'Yesterday, 23:59');
    expect(plural(1, 'file'), '1 file');
    expect(plural(2, 'file'), '2 files');
  });
}
