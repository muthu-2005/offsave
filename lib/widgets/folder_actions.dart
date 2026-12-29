import 'package:flutter/material.dart';

import '../models/status_source.dart';
import '../services/native_bridge.dart';
import '../utils/messages.dart';
import 'app_scope.dart';

void showMessage(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Runs the folder picker, explaining any rejected folder. Returns true once access is granted.
Future<bool> chooseFolder(BuildContext context, StatusSource source, {bool visibleParent = false}) async {
  try {
    return await AppScope.read(context).chooseFolder(source, visibleParent: visibleParent);
  } on NativeFailure catch (e) {
    if (!context.mounted) return false;
    final retry = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('That folder will not work'),
        content: Text(messageFor(e)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Try again')),
        ],
      ),
    );
    if (retry != true || !context.mounted) return false;
    return chooseFolder(context, source, visibleParent: visibleParent);
  }
}

Future<void> openWhatsApp(BuildContext context, StatusSource source) async {
  try {
    await AppScope.read(context).openWhatsApp(source);
  } on NativeFailure {
    if (context.mounted) showMessage(context, '${source.appName} is not installed on this phone.');
  }
}
