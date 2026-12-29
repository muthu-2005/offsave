import 'package:flutter/material.dart';

import '../models/media_item.dart';
import '../models/save_progress.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'app_scope.dart';

/// Saves [items] behind a progress sheet that stays up to report the outcome.
Future<void> showSaveSheet(BuildContext context, List<MediaItem> items) => showModalBottomSheet<void>(
  context: context,
  isDismissible: false,
  enableDrag: false,
  isScrollControlled: true,
  builder: (_) => _SaveSheet(items: items),
);

class _SaveSheet extends StatefulWidget {
  const _SaveSheet({required this.items});
  final List<MediaItem> items;

  @override
  State<_SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends State<_SaveSheet> {
  late final _progress = ValueNotifier(SaveProgress(total: widget.items.length));
  bool _cancelled = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    AppScope.read(context).save(widget.items, progress: _progress, isCancelled: () => _cancelled);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _progress,
    builder: (context, progress, _) => PopScope(
      canPop: progress.finished,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: progress.finished ? _Outcome(progress) : _running(context, progress),
          ),
        ),
      ),
    ),
  );

  Widget _running(BuildContext context, SaveProgress progress) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Saving ${plural(progress.total, 'file')}', style: text.titleLarge),
        const SizedBox(height: 6),
        Text('${progress.done} of ${progress.total} done', style: text.bodyMedium),
        const SizedBox(height: 18),
        TweenAnimationBuilder(
          tween: Tween(end: progress.done / progress.total),
          duration: const Duration(milliseconds: 180),
          builder: (_, value, _) =>
              LinearProgressIndicator(value: value, minHeight: 8, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(height: 18),
        OutlinedButton(
          onPressed: _cancelled ? null : () => setState(() => _cancelled = true),
          child: const Text('Stop'),
        ),
      ],
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome(this.progress);
  final SaveProgress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final failed = progress.failures.length;
    final title = failed > 0
        ? '${plural(failed, 'file')} could not be saved'
        : progress.cancelled
        ? 'Saving stopped'
        : progress.saved == 0
        ? 'Already saved'
        : '${plural(progress.saved, 'file')} saved';
    final lines = [
      if (progress.saved > 0)
        failed > 0 || progress.cancelled
            ? '${plural(progress.saved, 'file')} saved to Downloads/Offsave.'
            : 'Look in Downloads/Offsave.',
      if (progress.duplicates > 0) '${plural(progress.duplicates, 'file')} already there, not copied again.',
      ...progress.failures.values.toSet(),
      if (progress.cancelled) '${plural(progress.total - progress.done, 'file')} not saved.',
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          failed > 0 ? Icons.error_outline_rounded : Icons.check_circle_rounded,
          size: 36,
          color: failed > 0 ? AppColors.danger : AppColors.green,
        ),
        const SizedBox(height: 12),
        Text(title, style: text.titleLarge),
        const SizedBox(height: 6),
        for (final line in lines) Text(line, style: text.bodyMedium),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
        ),
      ],
    );
  }
}
