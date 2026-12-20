import 'package:flutter/material.dart';

class AppSheet {
  const AppSheet._();
  static Future<T?> show<T>(BuildContext context,
          {required WidgetBuilder builder,
          bool isScrollControlled = false,
          bool useSafeArea = true,
          bool isDismissible = true,
          bool enableDrag = true}) =>
      showModalBottomSheet<T>(
          context: context,
          builder: builder,
          isScrollControlled: isScrollControlled,
          useSafeArea: useSafeArea,
          isDismissible: isDismissible,
          enableDrag: enableDrag);
}
