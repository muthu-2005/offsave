import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/media_item.dart';
import '../repositories/media_repository.dart';

/// Loads a downscaled image, or a video's first frame, through the native decoder.
class NativeImage extends ImageProvider<NativeImage> {
  const NativeImage(this.repository, this.item, {required this.edge});

  final MediaRepository repository;
  final MediaItem item;
  final int edge;

  @override
  Future<NativeImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(NativeImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(key, decode), scale: 1);

  Future<ui.Codec> _load(NativeImage key, ImageDecoderCallback decode) async {
    try {
      final bytes = await repository.image(item, edge);
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } catch (_) {
      // Let a later attempt retry instead of caching the failure.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) => other is NativeImage && other.item == item && other.edge == edge;

  @override
  int get hashCode => Object.hash(item, edge);
}
