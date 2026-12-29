/// The WhatsApp edition statuses are read from. Ids match the Kotlin enum.
enum StatusSource {
  personal('WhatsApp', 'Personal'),
  business('WhatsApp Business', 'Business');

  const StatusSource(this.appName, this.shortName);

  final String appName;
  final String shortName;

  static StatusSource fromId(String? id) => values.firstWhere((s) => s.name == id, orElse: () => personal);
}

/// Whether statuses can currently be read from a source.
enum SourceHealth { loading, notConfigured, permissionLost, folderMissing, unavailable, ready }

class SourceInfo {
  const SourceInfo({this.installed = false, this.configured = false, this.permitted = false, this.folder});

  factory SourceInfo.fromMap(Map<Object?, Object?> map) => SourceInfo(
    installed: map['installed'] == true,
    configured: map['configured'] == true,
    permitted: map['permitted'] == true,
    folder: map['folder'] as String?,
  );

  final bool installed;
  final bool configured;
  final bool permitted;

  /// Path of the folder the user granted, for display only.
  final String? folder;
}
