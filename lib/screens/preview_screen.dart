import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/media_item.dart';
import '../services/native_bridge.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/messages.dart';
import '../widgets/app_scope.dart';
import '../widgets/folder_actions.dart';
import '../widgets/native_image.dart';
import '../widgets/video_view.dart';
import 'saved_screen.dart';

Future<void> openPreview(BuildContext context, List<MediaItem> items, int index, {bool saved = false}) =>
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => PreviewScreen(items: items, initialIndex: index, saved: saved),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(
              begin: 0.96,
              end: 1.0,
            ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation),
            child: child,
          ),
        ),
      ),
    );

/// Full-screen viewer. [saved] switches the actions from saving to managing the copy.
class PreviewScreen extends StatefulWidget {
  const PreviewScreen({super.key, required this.items, required this.initialIndex, required this.saved});
  final List<MediaItem> items;
  final int initialIndex;
  final bool saved;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  bool _zoomed = false;
  bool _saving = false;

  MediaItem get _item => widget.items[_index];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final item = _item;
    setState(() => _saving = true);
    final result = await AppScope.read(context).save([item]);
    if (!mounted) return;
    setState(() => _saving = false);
    showMessage(
      context,
      result.failures[item] ??
          (result.duplicates > 0 ? 'Already in Downloads/Offsave' : 'Saved to Downloads/Offsave'),
    );
  }

  Future<void> _openWith() async {
    try {
      await AppScope.read(context).openWith(_item);
    } on NativeFailure catch (e) {
      if (mounted) showMessage(context, messageFor(e));
    }
  }

  Future<void> _delete() async {
    if (await confirmDelete(context, [_item]) && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.black,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              _header(),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                  itemCount: widget.items.length,
                  onPageChanged: (index) => setState(() {
                    _index = index;
                    _zoomed = false;
                  }),
                  itemBuilder: (_, index) {
                    final item = widget.items[index];
                    if (item.isVideo) {
                      return VideoView(key: ValueKey(item.uri), item: item, active: index == _index);
                    }
                    return _ZoomableImage(
                      key: ValueKey(item.uri),
                      item: item,
                      onZoomChanged: (zoomed) => setState(() => _zoomed = zoomed),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 12, AppTheme.gutter, 12),
                child: widget.saved ? _savedActions() : _saveAction(library.isSaved(_item)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(6, 4, AppTheme.gutter, 8),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(formatWhen(_item.modified), style: AppTheme.text(15.5, 600, color: Colors.white)),
              FutureBuilder(
                future: AppScope.read(context).media.metadata(_item),
                builder: (_, snapshot) {
                  final meta = snapshot.data;
                  return Text(
                    [
                      formatBytes(_item.size),
                      if (meta?.width != null && meta?.height != null) '${meta!.width} × ${meta.height}',
                    ].join('  ·  '),
                    style: AppTheme.text(13, 400, color: Colors.white70),
                  );
                },
              ),
            ],
          ),
        ),
        Text('${_index + 1} / ${widget.items.length}', style: AppTheme.text(13, 500, color: Colors.white70)),
      ],
    ),
  );

  Widget _saveAction(bool isSaved) => SizedBox(
    width: double.infinity,
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        disabledBackgroundColor: Colors.white12,
        disabledForegroundColor: Colors.white,
      ),
      onPressed: isSaved || _saving ? null : _save,
      icon: _saving
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
            )
          : Icon(isSaved ? Icons.download_done_rounded : Icons.download_rounded),
      label: Text(
        _saving
            ? 'Saving'
            : isSaved
            ? 'Saved'
            : 'Save',
      ),
    ),
  );

  Widget _savedActions() {
    Widget action(IconData icon, String label, VoidCallback onPressed) => Expanded(
      child: TextButton(
        style: TextButton.styleFrom(foregroundColor: Colors.white),
        onPressed: onPressed,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon),
            const SizedBox(height: 4),
            Text(label, style: AppTheme.text(13, 500, color: Colors.white)),
          ],
        ),
      ),
    );
    return Row(
      children: [
        action(Icons.share_rounded, 'Share', () => AppScope.read(context).share([_item])),
        action(Icons.open_in_new_rounded, 'Open with', _openWith),
        action(Icons.delete_outline_rounded, 'Delete', _delete),
      ],
    );
  }
}

class _ZoomableImage extends StatefulWidget {
  const _ZoomableImage({super.key, required this.item, required this.onZoomChanged});
  final MediaItem item;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<_ZoomableImage> {
  final _transform = TransformationController();
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_onTransform);
  }

  void _onTransform() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged(zoomed);
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _toggleZoom(TapDownDetails details) {
    if (_zoomed) {
      _transform.value = Matrix4.identity();
      return;
    }
    const scale = 2.5;
    final p = details.localPosition;
    _transform.value = Matrix4.identity()
      ..translateByDouble(-p.dx * (scale - 1), -p.dy * (scale - 1), 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTapDown: _toggleZoom,
    onDoubleTap: () {},
    child: InteractiveViewer(
      transformationController: _transform,
      panEnabled: _zoomed,
      maxScale: 5,
      child: SizedBox.expand(
        child: Image(
          image: NativeImage(AppScope.read(context).media, widget.item, edge: 2560),
          fit: BoxFit.contain,
          semanticLabel: 'Image preview',
          errorBuilder: (_, _, _) => const PreviewError(),
          frameBuilder: (_, child, frame, sync) => sync || frame != null
              ? child
              : const Center(child: CircularProgressIndicator(color: Colors.white)),
        ),
      ),
    ),
  );
}
