import 'package:flutter/material.dart';

import '../models/status_source.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_scope.dart';
import '../widgets/folder_actions.dart';
import '../widgets/source_switch.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final storage = library.storage;
    return Scaffold(
      appBar: AppBar(toolbarHeight: kToolbarHeight + 4, title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 4, AppTheme.gutter, 28),
        children: [
          const _Heading('Show statuses from', first: true),
          const SourceSwitch(),
          const _Heading('Folder access'),
          Card(
            child: Column(
              children: [
                for (final s in StatusSource.values) ...[
                  if (s != StatusSource.values.first) const Divider(),
                  _FolderRow(source: s, info: library.sources[s] ?? const SourceInfo()),
                ],
              ],
            ),
          ),
          const _Heading('Storage'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Fact('Saved files', '${library.saved.length}  ·  ${formatBytes(library.savedBytes)}'),
                  if (storage != null && storage.total > 0) ...[
                    const SizedBox(height: 10),
                    _Fact(
                      'Free on this phone',
                      '${formatBytes(storage.free)} of ${formatBytes(storage.total)}',
                    ),
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                      value: 1 - storage.free / storage.total,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                      semanticsLabel: 'Storage used',
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text('Files are saved in Downloads/Offsave.', style: text.bodySmall),
                ],
              ),
            ),
          ),
          const _Heading('Privacy'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Nothing leaves your phone', style: text.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Offsave has no internet permission, no account, no ads and no tracking. '
                    'It can only read the folders you choose, and it never changes or deletes WhatsApp files.\n\n'
                    'Statuses belong to the people who posted them. Ask before you share one.',
                    style: text.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const _Heading('About'),
          Card(
            child: Column(
              children: [
                Padding(padding: const EdgeInsets.all(16), child: _Fact('Version', library.version)),
                const Divider(),
                ListTile(
                  title: Text('Open-source licences', style: text.titleMedium),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Offsave',
                    applicationVersion: library.version,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Offsave is an independent app. It is not made by, affiliated with or endorsed by WhatsApp.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.label, {this.first = false});
  final String label;
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: first ? 0 : 26, bottom: 10),
    child: Text(label, style: AppTheme.text(14.5, 600, color: AppColors.greenDeep)),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label, style: Theme.of(context).textTheme.titleMedium)),
      const SizedBox(width: 12),
      Text(value, style: Theme.of(context).textTheme.bodyMedium),
    ],
  );
}

class _FolderRow extends StatelessWidget {
  const _FolderRow({required this.source, required this.info});
  final StatusSource source;
  final SourceInfo info;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final connected = info.configured && info.permitted;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(source.appName, style: text.titleMedium)),
              Icon(
                connected ? Icons.check_circle_rounded : Icons.remove_circle_outline_rounded,
                size: 18,
                color: connected ? AppColors.green : AppColors.muted,
              ),
              const SizedBox(width: 6),
              Text(
                connected
                    ? 'Connected'
                    : info.configured
                    ? 'Access removed'
                    : 'Not connected',
                style: text.bodySmall,
              ),
              const SizedBox(width: 8),
            ],
          ),
          if (info.folder != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: Text(info.folder!, style: text.bodySmall),
            ),
          Wrap(
            children: [
              TextButton(
                style: TextButton.styleFrom(padding: const EdgeInsets.only(right: 16)),
                onPressed: () => chooseFolder(context, source),
                child: Text(info.configured ? 'Change folder' : 'Choose folder'),
              ),
              if (info.configured)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () => AppScope.read(context).forgetFolder(source),
                  child: const Text('Remove access'),
                )
              else
                TextButton(
                  onPressed: () => chooseFolder(context, source, visibleParent: true),
                  child: const Text('Folder hidden?'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
