import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offsave/app.dart';
import 'package:offsave/services/library_controller.dart';
import 'package:offsave/widgets/media_tile.dart';

import 'fake_native.dart';

void main() {
  late FakeNative native;

  Future<void> launch(WidgetTester tester, {Size size = const Size(360, 720), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(OffsaveApp(controller: LibraryController()));
    expect(find.text('No Internet. Just Save.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Finder tab(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

  setUp(() {
    native = FakeNative();
    native.statuses['personal'] = [
      FakeNative.file('a.jpg'),
      FakeNative.file('b.jpg'),
      FakeNative.file('v.mp4'),
    ];
  });

  testWidgets('first run asks for a folder, then opens Home', (tester) async {
    native
      ..setupDone = false
      ..listErrors['personal'] = 'NOT_CONFIGURED';
    await launch(tester);
    expect(find.text('Choose where your statuses are'), findsOneWidget);
    await tester.tap(find.text('Choose folder'));
    await tester.pumpAndSettle();
    expect(find.text('Recent statuses'), findsOneWidget);
    expect(find.byType(MediaTile), findsNWidgets(3));
  });

  testWidgets('a wrong folder is explained and setup stays open', (tester) async {
    native
      ..setupDone = false
      ..listErrors['personal'] = 'NOT_CONFIGURED'
      ..pickError = 'WRONG_FOLDER';
    await launch(tester);
    await tester.tap(find.text('Choose folder'));
    await tester.pumpAndSettle();
    expect(find.textContaining('does not hold WhatsApp statuses'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Choose where your statuses are'), findsOneWidget);
  });

  testWidgets('opening the hidden-folder help scrolls its button into reach', (tester) async {
    native
      ..setupDone = false
      ..listErrors['personal'] = 'NOT_CONFIGURED';
    await launch(tester);
    await tester.scrollUntilVisible(find.text('Opened somewhere else?'), 60);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Opened somewhere else?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open the containing folder'));
    await tester.pumpAndSettle();
    expect(find.text('Recent statuses'), findsOneWidget);
  });

  testWidgets('removed permission offers to reconnect', (tester) async {
    native.listErrors['personal'] = 'PERMISSION_LOST';
    await launch(tester);
    expect(find.text('Folder access was removed'), findsOneWidget);
  });

  testWidgets('select all, save, then manage in Saved', (tester) async {
    await launch(tester);
    await tester.tap(tab('Images'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save 2 images'));
    await tester.pumpAndSettle();
    expect(find.text('2 files saved'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Select'), findsOneWidget);

    await tester.tap(tab('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Images (2)'), findsOneWidget);
    await tester.longPress(find.byType(MediaTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(native.saved.length, 2, reason: 'nothing is deleted before confirming');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(native.saved.length, 1);
  });

  testWidgets('Back leaves selection before leaving the tab', (tester) async {
    await launch(tester);
    await tester.tap(tab('Images'));
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(MediaTile).first);
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Select'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Recent statuses'), findsOneWidget);
  });

  testWidgets('small screen with large text does not overflow on any tab', (tester) async {
    await launch(tester, size: const Size(320, 600), textScale: 1.5);
    for (final label in ['Images', 'Videos', 'Saved', 'Settings', 'Home']) {
      await tester.tap(tab(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }
  });
}
