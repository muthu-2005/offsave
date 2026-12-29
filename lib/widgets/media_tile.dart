import 'package:flutter/material.dart';

import '../models/media_item.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'app_scope.dart';
import 'native_image.dart';

class MediaTile extends StatelessWidget {
  const MediaTile({
    super.key,
    required this.item,
    required this.onTap,
    this.onLongPress,
    this.selecting = false,
    this.selected = false,
    this.showSavedBadge = true,
  });

  final MediaItem item;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool selecting;
  final bool selected;
  final bool showSavedBadge;

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final isSaved = showSavedBadge && library.isSaved(item);
    final kind = item.isVideo ? 'Video' : 'Image';
    return Semantics(
      button: true,
      selected: selecting ? selected : null,
      label: '$kind, ${formatWhen(item.modified)}${isSaved ? ', saved' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedScale(
        scale: selected ? 0.93 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: AppColors.mint),
              Image(
                image: NativeImage(library.media, item, edge: 480),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                frameBuilder: (_, child, frame, sync) => AnimatedOpacity(
                  opacity: sync || frame != null ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: child,
                ),
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, color: AppColors.muted),
              ),
              if (item.isVideo) Positioned(left: 6, bottom: 6, child: _DurationBadge(item: item)),
              if (isSaved && !selecting)
                const Positioned(
                  right: 6,
                  bottom: 6,
                  child: _Dot(color: AppColors.green, icon: Icons.download_done_rounded),
                ),
              if (selected) ColoredBox(color: AppColors.green.withValues(alpha: 0.28)),
              if (selecting)
                Positioned(
                  right: 6,
                  top: 6,
                  child: _Dot(
                    color: selected ? AppColors.green : Colors.black38,
                    icon: selected ? Icons.check_rounded : null,
                  ),
                ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: onTap, onLongPress: onLongPress),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, this.icon});
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 1.5),
    ),
    child: icon == null ? null : Icon(icon, size: 14, color: Colors.white),
  );
}

class _DurationBadge extends StatelessWidget {
  const _DurationBadge({required this.item});
  final MediaItem item;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(4, 2, 7, 2),
    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.play_arrow_rounded, size: 16, color: Colors.white),
        FutureBuilder(
          future: AppScope.read(context).media.metadata(item),
          builder: (_, snapshot) {
            final duration = snapshot.data?.duration;
            return Text(
              duration == null ? 'Video' : formatDuration(duration),
              style: AppTheme.text(11.5, 600, color: Colors.white),
            );
          },
        ),
      ],
    ),
  );
}
