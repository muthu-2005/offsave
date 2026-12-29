import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/offsave_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.onRetry});

  /// Set when startup failed.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder: (_, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const OffsaveLogo(size: 96),
              const SizedBox(height: 22),
              Text('Offsave', style: text.displaySmall),
              const SizedBox(height: 6),
              Text('No Internet. Just Save.', style: text.bodyLarge?.copyWith(color: AppColors.muted)),
              if (onRetry != null) ...[
                const SizedBox(height: 28),
                Text('Offsave could not start.', style: text.bodyMedium),
                TextButton(onPressed: onRetry, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
