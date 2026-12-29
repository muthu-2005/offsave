import 'package:flutter/material.dart';

import '../models/status_source.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_scope.dart';
import '../widgets/media_grid.dart';
import '../widgets/media_tile.dart';
import '../widgets/message_panel.dart';
import '../widgets/offsave_logo.dart';
import '../widgets/source_switch.dart';
import 'preview_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenImages, required this.onOpenVideos});
  final VoidCallback onOpenImages;
  final VoidCallback onOpenVideos;

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final hasItems = library.health == SourceHealth.ready && library.recent.isNotEmpty;
    const side = EdgeInsets.symmetric(horizontal: AppTheme.gutter);

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: library.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 14, 10, 18),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const OffsaveLogo(size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Offsave', style: text.titleLarge),
                          Text('No Internet. Just Save.', style: text.bodySmall),
                        ],
                      ),
                    ),
                    const _RefreshButton(),
                  ],
                ),
              ),
            ),
            const SliverPadding(
              padding: side,
              sliver: SliverToBoxAdapter(child: SourceSwitch()),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 14, AppTheme.gutter, 24),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: _CountCard(
                        icon: Icons.image_rounded,
                        count: library.images.length,
                        noun: 'Images',
                        filled: true,
                        onTap: onOpenImages,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _CountCard(
                        icon: Icons.play_circle_rounded,
                        count: library.videos.length,
                        noun: 'Videos',
                        onTap: onOpenVideos,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (hasItems) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 12),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(child: Text('Recent statuses', style: text.titleLarge)),
                      if (library.lastRefreshed case final time?)
                        Text('Updated ${formatWhen(time).split(', ').last}', style: text.bodySmall),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 24),
                sliver: SliverGrid.builder(
                  gridDelegate: mediaGridDelegate,
                  itemCount: library.recent.length,
                  itemBuilder: (context, index) => MediaTile(
                    item: library.recent[index],
                    onTap: () => openPreview(context, library.recent, index),
                  ),
                ),
              ),
            ] else
              const SliverPadding(
                padding: side,
                sliver: SliverToBoxAdapter(child: SourceStatePanel()),
              ),
          ],
        ),
      ),
    );
  }
}

class _RefreshButton extends StatefulWidget {
  const _RefreshButton();

  @override
  State<_RefreshButton> createState() => _RefreshButtonState();
}

class _RefreshButtonState extends State<_RefreshButton> with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final library = AppScope.read(context);
    _spin.forward(from: 0);
    await library.refresh();
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Refresh',
    onPressed: _refresh,
    icon: RotationTransition(turns: _spin, child: const Icon(Icons.refresh_rounded)),
  );
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.icon,
    required this.count,
    required this.noun,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final int count;
  final String noun;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? Colors.white : AppColors.ink;
    return Card(
      color: filled ? AppColors.green : Colors.white,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: filled ? AppColors.green : AppColors.line),
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$count', style: AppTheme.text(34, 700, height: 1.1, color: foreground)),
                    const SizedBox(height: 2),
                    Text(
                      noun,
                      style: AppTheme.text(14.5, 500, color: filled ? Colors.white : AppColors.muted),
                    ),
                  ],
                ),
              ),
              Icon(icon, size: 30, color: filled ? Colors.white : AppColors.green),
            ],
          ),
        ),
      ),
    );
  }
}
