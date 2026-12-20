import 'package:flutter/material.dart';
import 'app_text.dart';

class AppTile extends StatelessWidget {
  const AppTile(
      {super.key,
      required this.title,
      this.subtitle,
      this.leading,
      this.trailing,
      this.onTap,
      this.padding = const EdgeInsets.symmetric(vertical: 10)});
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => ListTile(
      contentPadding: padding,
      leading: leading,
      title: AppText.body(title),
      subtitle: subtitle == null ? null : AppText.caption(subtitle!),
      trailing: trailing,
      onTap: onTap);
}
