import 'package:flutter/widgets.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_spacing.dart';

class AppPadding extends Padding {
  const AppPadding.screen({required Widget child, Key? key})
      : super(
            key: key,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: child);
  const AppPadding.card({required Widget child, Key? key})
      : super(
            key: key,
            padding: const EdgeInsets.all(AppDimensions.cardPadding),
            child: child);
  const AppPadding.custom(
      {required EdgeInsetsGeometry padding, required Widget child, Key? key})
      : super(key: key, padding: padding, child: child);
}
