import 'package:flutter/material.dart';

import '../services/media_selection.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_scope.dart';
import '../widgets/media_grid.dart';
import '../widgets/message_panel.dart';
import '../widgets/save_sheet.dart';
import '../widgets/selection_bars.dart';
import 'preview_screen.dart';

/// The Images and Videos tabs.
class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key, required this.videos, required this.selection});
  final bool videos;
  final MediaSelection selection;

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final items = videos ? library.videos : library.images;
    final noun = videos ? 'video' : 'image';

    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) {
        final selected = selection.from(items);
        return Scaffold(
          appBar: SelectionAppBar(title: videos ? 'Videos' : 'Images', items: items, selection: selection),
          body: Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: library.refresh,
                  child: items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 4, AppTheme.gutter, 20),
                          children: [SourceStatePanel(emptyNoun: '${noun}s')],
                        )
                      : MediaGrid(
                          items: items,
                          selection: selection,
                          onOpen: (index) => openPreview(context, items, index),
                        ),
                ),
              ),
              SelectionActions(
                visible: selection.active,
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: selected.isEmpty
                          ? null
                          : () async {
                              await showSaveSheet(context, selected);
                              selection.clear();
                            },
                      icon: const Icon(Icons.download_rounded),
                      label: Text(
                        selected.isEmpty
                            ? 'Select ${noun}s to save'
                            : 'Save ${plural(selected.length, noun)}',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
