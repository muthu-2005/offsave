import 'package:flutter/material.dart';

import '../models/media_item.dart';
import '../services/media_selection.dart';
import '../theme/app_theme.dart';
import 'media_tile.dart';

const mediaGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 150,
  mainAxisSpacing: 6,
  crossAxisSpacing: 6,
  childAspectRatio: 0.82,
);

/// A selectable grid: tap opens, long-press starts selecting.
class MediaGrid extends StatelessWidget {
  const MediaGrid({
    super.key,
    required this.items,
    required this.selection,
    required this.onOpen,
    this.showSavedBadge = true,
  });

  final List<MediaItem> items;
  final MediaSelection selection;
  final ValueChanged<int> onOpen;
  final bool showSavedBadge;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: selection,
    builder: (context, _) => GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 4, AppTheme.gutter, 20),
      gridDelegate: mediaGridDelegate,
      itemCount: items.length,
      itemBuilder: (_, index) {
        final item = items[index];
        return MediaTile(
          key: ValueKey(item.uri),
          item: item,
          showSavedBadge: showSavedBadge,
          selecting: selection.active,
          selected: selection.contains(item),
          onTap: () => selection.active ? selection.toggle(item) : onOpen(index),
          onLongPress: () => selection.active ? selection.toggle(item) : selection.begin(item),
        );
      },
    ),
  );
}
