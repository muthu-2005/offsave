import 'package:flutter/material.dart';

import '../models/status_source.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scope.dart';
import '../widgets/folder_actions.dart';
import '../widgets/offsave_logo.dart';

class PermissionSetupScreen extends StatefulWidget {
  const PermissionSetupScreen({super.key});

  @override
  State<PermissionSetupScreen> createState() => _PermissionSetupScreenState();
}

class _PermissionSetupScreenState extends State<PermissionSetupScreen> {
  StatusSource? _picked;
  final _fallbackKey = GlobalKey();

  /// The fallback sits at the end of the list, so opening it would leave its button off screen.
  Future<void> _revealFallback(bool expanded) async {
    if (!expanded) return;
    await WidgetsBinding.instance.endOfFrame;
    final target = _fallbackKey.currentContext;
    if (target == null || !target.mounted) return;
    await Scrollable.ensureVisible(
      target,
      alignment: 1,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Future<void> _connect(StatusSource source, {bool visibleParent = false}) async {
    final library = AppScope.read(context);
    if (await chooseFolder(context, source, visibleParent: visibleParent)) await library.finishSetup();
  }

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    bool installed(StatusSource s) => library.sources[s]?.installed ?? false;
    final source = _picked ?? StatusSource.values.firstWhere(installed, orElse: () => StatusSource.personal);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                children: [
                  const Align(alignment: Alignment.centerLeft, child: OffsaveLogo(size: 56)),
                  const SizedBox(height: 22),
                  Text('Choose where your statuses are', style: text.headlineMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Offsave reads one folder that you pick. Everything stays on this phone.',
                    style: text.bodyLarge?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 22),
                  RadioGroup<StatusSource>(
                    groupValue: source,
                    onChanged: (value) => setState(() => _picked = value),
                    child: Card(
                      child: Column(
                        children: [
                          for (final s in StatusSource.values) ...[
                            if (s != StatusSource.values.first) const Divider(),
                            RadioListTile<StatusSource>(
                              value: s,
                              title: Text(s.appName, style: text.titleMedium),
                              subtitle: Text(
                                installed(s) ? 'Installed' : 'Not installed',
                                style: text.bodySmall,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text('What happens next', style: text.titleMedium),
                  const SizedBox(height: 12),
                  _Step(1, 'View a status in ${source.appName} first, so the folder exists.'),
                  const _Step(2, 'Android opens its folder screen at .Statuses.'),
                  const _Step(
                    3,
                    'Tap “Use this folder”, then “Allow”. It may say “No items”; that is normal.',
                  ),
                  const SizedBox(height: 4),
                  Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      onExpansionChanged: _revealFallback,
                      // Opens at once so the scroll can measure the final layout.
                      expansionAnimationStyle: AnimationStyle.noAnimation,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      title: Text('Opened somewhere else?', style: text.titleMedium),
                      children: [
                        Text(
                          '.Statuses is a hidden folder, and some phones do not show it. '
                          'Choose the folder that contains it instead:\n\n'
                          'Android › media › ${source == StatusSource.personal ? 'com.whatsapp' : 'com.whatsapp.w4b'}',
                          style: text.bodyMedium,
                        ),
                        TextButton(
                          key: _fallbackKey,
                          onPressed: () => _connect(source, visibleParent: true),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          child: const Text('Open the containing folder'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _connect(source),
                      child: const Text('Choose folder'),
                    ),
                  ),
                  TextButton(onPressed: library.finishSetup, child: const Text('Not now')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.label);
  final int number;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
          child: Text('$number', style: AppTheme.text(13, 700, color: AppColors.greenDeep)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ),
      ],
    ),
  );
}
