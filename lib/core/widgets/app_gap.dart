import 'package:flutter/widgets.dart';
import '../theme/app_spacing.dart';

/// Consistent empty space; [horizontal] creates a width-only gap.
class AppGap extends SizedBox {
  const AppGap.xs({super.key}) : super(height: AppSpacing.xs);
  const AppGap.sm({super.key}) : super(height: AppSpacing.sm);
  const AppGap.md({super.key}) : super(height: AppSpacing.md);
  const AppGap.lg({super.key}) : super(height: AppSpacing.lg);
  const AppGap.horizontal(double width, {Key? key})
      : super(key: key, width: width);
  const AppGap.vertical(double height, {Key? key})
      : super(key: key, height: height);
}
