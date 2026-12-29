import 'package:flutter/widgets.dart';

import '../services/library_controller.dart';

/// Makes the [LibraryController] available to the tree and rebuilds dependents when it changes.
class AppScope extends InheritedNotifier<LibraryController> {
  const AppScope({super.key, required LibraryController controller, required super.child})
    : super(notifier: controller);

  static LibraryController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// For callbacks: no rebuild subscription.
  static LibraryController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
