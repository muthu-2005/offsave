import 'package:flutter/foundation.dart';

import '../models/media_item.dart';

/// Multi-select state for one grid.
class MediaSelection extends ChangeNotifier {
  final _items = <MediaItem>{};
  bool _active = false;

  bool get active => _active;
  int get count => _items.length;
  bool contains(MediaItem item) => _items.contains(item);

  /// Selected items in the order they appear in [source]; items that vanished are dropped.
  List<MediaItem> from(List<MediaItem> source) => source.where(_items.contains).toList();

  void begin([MediaItem? item]) {
    _active = true;
    if (item != null) _items.add(item);
    notifyListeners();
  }

  void toggle(MediaItem item) {
    if (!_items.remove(item)) _items.add(item);
    notifyListeners();
  }

  void toggleAll(List<MediaItem> source) {
    if (source.every(_items.contains)) {
      _items.clear();
    } else {
      _items.addAll(source);
    }
    notifyListeners();
  }

  void clear() {
    if (!_active && _items.isEmpty) return;
    _active = false;
    _items.clear();
    notifyListeners();
  }
}
