import 'package:flutter/material.dart';

import '../models/status_source.dart';
import '../theme/app_theme.dart';
import 'app_scope.dart';
import 'folder_actions.dart';

/// An empty or blocked state: what is going on, and the action that moves past it.
class MessagePanel extends StatelessWidget {
  const MessagePanel({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(AppTheme.radius)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 30, color: AppColors.green),
          const SizedBox(height: 14),
          Text(title, style: text.titleLarge),
          const SizedBox(height: 6),
          Text(body, style: text.bodyMedium),
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// Explains why no statuses are showing for the current source.
class SourceStatePanel extends StatelessWidget {
  const SourceStatePanel({super.key, this.emptyNoun = 'statuses'});
  final String emptyNoun;

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final source = library.source;
    final app = source.appName;
    final installed = library.sources[source]?.installed ?? false;
    void choose() => chooseFolder(context, source);
    void open() => openWhatsApp(context, source);

    return switch (library.health) {
      SourceHealth.loading => const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      ),
      SourceHealth.notConfigured => MessagePanel(
        icon: Icons.folder_open_rounded,
        title: 'Connect $app',
        body: 'Offsave needs your permission to read the folder where $app keeps statuses you have viewed.',
        actionLabel: 'Choose folder',
        onAction: choose,
      ),
      SourceHealth.permissionLost => MessagePanel(
        icon: Icons.lock_outline_rounded,
        title: 'Folder access was removed',
        body: 'Android no longer lets Offsave read the $app folder. Choose it again to continue.',
        actionLabel: 'Choose folder again',
        onAction: choose,
      ),
      SourceHealth.folderMissing => MessagePanel(
        icon: Icons.folder_off_outlined,
        title: 'No status folder yet',
        body: installed
            ? '$app creates this folder after you view a status. View one, then come back.'
            : '$app is not installed on this phone, so there are no statuses to show.',
        actionLabel: installed ? 'Open $app' : 'Choose another folder',
        onAction: installed ? open : choose,
      ),
      SourceHealth.unavailable => MessagePanel(
        icon: Icons.error_outline_rounded,
        title: 'The folder could not be read',
        body: 'Android returned an error while opening the $app folder.',
        actionLabel: 'Try again',
        onAction: library.refresh,
      ),
      SourceHealth.ready => MessagePanel(
        icon: Icons.hourglass_empty_rounded,
        title: 'No $emptyNoun right now',
        body: 'View a status in $app and let it load fully. It will appear here when you return.',
        actionLabel: installed ? 'Open $app' : 'Refresh',
        onAction: installed ? open : library.refresh,
      ),
    };
  }
}
