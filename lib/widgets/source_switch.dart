import 'package:flutter/material.dart';

import '../models/status_source.dart';
import 'app_scope.dart';

class SourceSwitch extends StatelessWidget {
  const SourceSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<StatusSource>(
        showSelectedIcon: false,
        segments: [
          for (final s in StatusSource.values)
            ButtonSegment(
              value: s,
              label: Text(s.shortName),
              icon: Icon(
                s == StatusSource.personal ? Icons.person_outline_rounded : Icons.storefront_outlined,
                size: 20,
              ),
            ),
        ],
        selected: {library.source},
        onSelectionChanged: (value) => library.selectSource(value.single),
      ),
    );
  }
}
