import 'package:flutter/material.dart';

import 'screens/permission_setup_screen.dart';
import 'screens/shell_screen.dart';
import 'screens/splash_screen.dart';
import 'services/library_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/app_scope.dart';

class OffsaveApp extends StatefulWidget {
  const OffsaveApp({super.key, required this.controller});
  final LibraryController controller;

  @override
  State<OffsaveApp> createState() => _OffsaveAppState();
}

class _OffsaveAppState extends State<OffsaveApp> {
  bool _ready = false;
  bool _failed = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Statuses appear and expire while the user is in WhatsApp.
    _lifecycle = AppLifecycleListener(
      onShow: () {
        if (_ready) widget.controller.refresh();
      },
    );
    _start();
  }

  Future<void> _start() async {
    setState(() => _failed = false);
    try {
      await Future.wait([widget.controller.start(), Future<void>.delayed(const Duration(milliseconds: 900))]);
      if (mounted) setState(() => _ready = true);
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    controller: widget.controller,
    child: MaterialApp(
      title: 'Offsave',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) {
          final library = AppScope.of(context);
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: !_ready
                ? SplashScreen(onRetry: _failed ? _start : null)
                : library.setupDone
                ? const ShellScreen()
                : const PermissionSetupScreen(),
          );
        },
      ),
    ),
  );
}
