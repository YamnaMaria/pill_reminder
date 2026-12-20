import 'package:flutter/widgets.dart';
import 'app_card.dart';
import 'app_text.dart';

class AppStatCard extends StatelessWidget {
  const AppStatCard(
      {super.key,
      required this.value,
      required this.label,
      this.icon,
      this.child});
  final String value;
  final String label;
  final Widget? icon;
  final Widget? child;
  @override
  Widget build(BuildContext context) => AppCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (icon != null) icon!,
        AppText.title(value),
        AppText.caption(label),
        if (child != null) child!
      ]));
}
