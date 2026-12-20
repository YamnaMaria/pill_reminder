import 'package:flutter/material.dart';

class AppDialog {
  const AppDialog._();
  static Future<T?> show<T>(BuildContext context, {required WidgetBuilder builder, bool barrierDismissible = true}) => showDialog<T>(context: context, builder: builder, barrierDismissible: barrierDismissible);
  static Future<bool> confirm(BuildContext context, {required String title, required String message, String cancel = 'Cancel', String confirm = 'Confirm', bool destructive = false}) async => (await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: Text(title), content: Text(message), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(cancel)), TextButton(onPressed: () => Navigator.pop(context, true), child: Text(confirm, style: destructive ? const TextStyle(color: Colors.red) : null))])) ?? false);
}
