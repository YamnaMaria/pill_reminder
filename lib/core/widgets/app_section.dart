import 'package:flutter/widgets.dart';
import 'app_text.dart';
import 'app_gap.dart';

class AppSection extends StatelessWidget {
  const AppSection(
      {super.key,
      required this.title,
      required this.child,
      this.subtitle,
      this.trailing,
      this.header,
      this.gap = 12});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final Widget? header;
  final double gap;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        header ??
            Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    AppText.title(title),
                    if (subtitle != null) AppText.caption(subtitle!)
                  ])),
              if (trailing != null) trailing!
            ]),
        AppGap.vertical(gap),
        child
      ]);
}
