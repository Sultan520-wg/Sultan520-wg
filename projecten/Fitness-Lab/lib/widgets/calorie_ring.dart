import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class CalorieRing extends StatelessWidget {
  const CalorieRing({
    required this.consumed,
    required this.target,
    this.size = 164,
    super.key,
  });

  final int consumed;
  final int target;
  final double size;

  @override
  Widget build(BuildContext context) {
    final remaining = target - consumed;
    final progress = target == 0 ? 0.0 : (consumed / target).clamp(0.0, 1.0);
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 12,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColors.line,
                valueColor: const AlwaysStoppedAnimation(AppColors.lime),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  remaining < 0 ? '0' : '$remaining',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  remaining < 0 ? 'boven doel' : 'kcal over',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}