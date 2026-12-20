import 'package:flutter/widgets.dart';

import '../theme/app_spacing.dart';

/// Consistent empty space helper using centralized spacing tokens.
class AppGap extends SizedBox {
  const AppGap.xxs({super.key}) : super(height: AppSpacing.xxs);
  const AppGap.xs({super.key}) : super(height: AppSpacing.xs);
  const AppGap.sm({super.key}) : super(height: AppSpacing.sm);
  const AppGap.md({super.key}) : super(height: AppSpacing.md);
  const AppGap.lg({super.key}) : super(height: AppSpacing.lg);
  const AppGap.xl({super.key}) : super(height: AppSpacing.xl);
  const AppGap.xxl({super.key}) : super(height: AppSpacing.xxl);
  const AppGap.horizontal(double width, {super.key}) : super(width: width);
  const AppGap.vertical(double height, {super.key}) : super(height: height);
}
