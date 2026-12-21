import 'package:flutter/widgets.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_spacing.dart';

class AppPadding extends Padding {
  const AppPadding.screen({
    required Widget child,
    super.key,
  }) : super(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.pageTop,
            AppSpacing.page,
            AppSpacing.pageBottom,
          ),
          child: child,
        );

  const AppPadding.card({
    required Widget child,
    super.key,
  }) : super(
          padding: const EdgeInsets.all(
            AppDimensions.cardPadding,
          ),
          child: child,
        );

  const AppPadding.custom({
    required super.padding,
    required Widget child,
    super.key,
  }) : super(
          child: child,
        );
}
