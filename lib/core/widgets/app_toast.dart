import 'package:flutter/material.dart';

class AppToast {
  const AppToast._();
  static void show(BuildContext context, String message, {Duration duration = const Duration(seconds: 2)}) => ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(message), duration: duration));
  static void success(BuildContext context, String message) => show(context, message);
  static void error(BuildContext context, String message) => show(context, message);
  static void info(BuildContext context, String message) => show(context, message);
}
