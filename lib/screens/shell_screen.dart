import 'package:flutter/material.dart';

import '../services/media_selection.dart';
import '../theme/app_theme.dart';
import 'gallery_screen.dart';
import 'home_screen.dart';
import 'saved_screen.dart';
import 'settings_screen.dart';

/// Hosts the five tabs. Back leaves selection first, then returns to Home, then exits.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tab = 0;
  final _images = MediaSelection();
  final _videos = MediaSelection();
  final _saved = MediaSelection();
  late final _selections = [_images, _videos, _saved];

  @override
  void dispose() {
    for (final s in _selections) {
      s.dispose();
    }
    super.dispose();
  }

  void _go(int tab) {
    if (tab == _tab) return;
    for (final s in _selections) {
      s.clear();
    }
    setState(() => _tab = tab);
  }

  void _back() {
    final selecting = _selections.where((s) => s.active).firstOrNull;
    selecting != null ? selecting.clear() : _go(0);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(_selections),
    builder: (context, child) => PopScope(
      canPop: _tab == 0 && !_selections.any((s) => s.active),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: child!,
    ),
    child: Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(onOpenImages: () => _go(1), onOpenVideos: () => _go(2)),
          GalleryScreen(videos: false, selection: _images),
          GalleryScreen(videos: true, selection: _videos),
          SavedScreen(selection: _saved),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _go,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.image_outlined),
              selectedIcon: Icon(Icons.image_rounded),
              label: 'Images',
            ),
            NavigationDestination(
              icon: Icon(Icons.play_circle_outline_rounded),
              selectedIcon: Icon(Icons.play_circle_rounded),
              label: 'Videos',
            ),
            NavigationDestination(
              icon: Icon(Icons.download_outlined),
              selectedIcon: Icon(Icons.download_done_rounded),
              label: 'Saved',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    ),
  );
}
