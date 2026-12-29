import 'package:flutter/material.dart';

import '../models/media_item.dart';
import '../services/media_selection.dart';
import '../theme/app_theme.dart';

/// App bar that turns into a selection header while [selection] is active.
class SelectionAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SelectionAppBar({super.key, required this.title, required this.items, required this.selection});

  final String title;
  final List<MediaItem> items;
  final MediaSelection selection;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    if (!selection.active) {
      return AppBar(
        toolbarHeight: preferredSize.height,
        title: Text(title),
        actions: [
          if (items.isNotEmpty) TextButton(onPressed: selection.begin, child: const Text('Select')),
          const SizedBox(width: 10),
        ],
      );
    }
    final all = items.isNotEmpty && items.every(selection.contains);
    return AppBar(
      toolbarHeight: preferredSize.height,
      titleSpacing: 0,
      leading: IconButton(
        tooltip: 'Stop selecting',
        onPressed: selection.clear,
        icon: const Icon(Icons.close_rounded),
      ),
      title: Text('${selection.from(items).length} selected', style: Theme.of(context).textTheme.titleLarge),
      actions: [
        TextButton(
          onPressed: () => selection.toggleAll(items),
          child: Text(all ? 'Clear all' : 'Select all'),
        ),
        const SizedBox(width: 10),
      ],
    );
  }
}

/// Slides up from the bottom while selecting.
class SelectionActions extends StatelessWidget {
  const SelectionActions({super.key, required this.visible, required this.children});
  final bool visible;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 180),
    curve: Curves.easeOut,
    alignment: Alignment.topCenter,
    child: !visible
        ? const SizedBox(width: double.infinity)
        : Container(
            padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 12, AppTheme.gutter, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Row(children: children),
          ),
  );
}
