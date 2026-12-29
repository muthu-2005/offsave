import 'package:flutter/material.dart';

import '../models/media_item.dart';
import '../services/media_selection.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_scope.dart';
import '../widgets/folder_actions.dart';
import '../widgets/media_grid.dart';
import '../widgets/message_panel.dart';
import '../widgets/selection_bars.dart';
import 'preview_screen.dart';

/// Asks first, then deletes saved copies. Returns true if the user went ahead.
Future<bool> confirmDelete(BuildContext context, List<MediaItem> items) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete ${plural(items.length, 'saved file')}?'),
      content: const Text(
        'This removes the copy in Downloads/Offsave. The original status in WhatsApp is not touched.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  final failed = await AppScope.read(context).deleteSaved(items);
  if (context.mounted) {
    showMessage(
      context,
      failed == 0
          ? '${plural(items.length, 'file')} deleted'
          : '${plural(failed, 'file')} could not be deleted. Remove them with your Files app.',
    );
  }
  return true;
}

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key, required this.selection});
  final MediaSelection selection;

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  bool _videos = false;

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final selection = widget.selection;
    final items = library.saved.where((i) => i.isVideo == _videos).toList();
    final videoCount = library.saved.where((i) => i.isVideo).length;

    return ListenableBuilder(
      listenable: selection,
      builder: (context, _) {
        final selected = selection.from(items);
        return Scaffold(
          appBar: SelectionAppBar(title: 'Saved', items: items, selection: selection),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: false,
                        label: Text('Images (${library.saved.length - videoCount})'),
                      ),
                      ButtonSegment(value: true, label: Text('Videos ($videoCount)')),
                    ],
                    selected: {_videos},
                    onSelectionChanged: (value) {
                      selection.clear();
                      setState(() => _videos = value.single);
                    },
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: library.refresh,
                  child: items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
                          children: [
                            MessagePanel(
                              icon: Icons.download_rounded,
                              title: _videos ? 'No saved videos' : 'No saved images',
                              body:
                                  '${_videos ? 'Videos' : 'Images'} you save go to Downloads/Offsave and stay after the status expires.',
                            ),
                          ],
                        )
                      : MediaGrid(
                          items: items,
                          selection: selection,
                          showSavedBadge: false,
                          onOpen: (index) => openPreview(context, items, index, saved: true),
                        ),
                ),
              ),
              SelectionActions(
                visible: selection.active,
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                      onPressed: selected.isEmpty
                          ? null
                          : () async {
                              if (await confirmDelete(context, selected)) selection.clear();
                            },
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Delete'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: selected.isEmpty ? null : () => library.share(selected),
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('Share'),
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
