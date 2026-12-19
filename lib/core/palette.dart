import 'theme/app_colors.dart';

/// Backwards-compatible palette facade. New code should import AppColors.
@Deprecated('Use AppColors from core/theme/index.dart')
abstract final class P {
  static const canvas = AppColors.canvas;
  static const paper = AppColors.surface;
  static const ink = AppColors.ink;
  static const muted = AppColors.muted;
  static const plum = AppColors.primary;
  static const plumDeep = AppColors.primaryDeep;
  static const mauve = AppColors.mauve;
  static const rose = AppColors.rose;
  static const blush = AppColors.blush;
  static const champagne = AppColors.champagne;
  static const gold = AppColors.gold;
  static const sage = AppColors.sage;
  static const sageLight = AppColors.sageLight;
  static const lilac = AppColors.lilac;
  static const line = AppColors.line;
  static const white = AppColors.white;
  static const violet = AppColors.violet;
  static const blue = AppColors.blue;
  static const cyan = AppColors.cyan;
  static const ice = AppColors.ice;
}
