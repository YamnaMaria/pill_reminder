import 'package:flutter/animation.dart';

abstract final class AppAnimations {
  static const Duration quick = Duration(milliseconds: 180);
  static const Duration standard = Duration(milliseconds: 300);
  static const Duration emphasis = Duration(milliseconds: 450);
  static const Curve standardCurve = Curves.easeOutCubic;
}
