import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Flexible scaffold wrapper; screen-specific app bars and scroll behavior remain opt-in.
class AppScaffold extends StatelessWidget {
  const AppScaffold(
      {super.key,
      required this.body,
      this.appBar,
      this.backgroundColor = AppColors.canvas,
      this.safeArea = true,
      this.dismissKeyboard = true,
      this.resizeToAvoidBottomInset,
      this.bottomNavigationBar,
      this.floatingActionButton});
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Color backgroundColor;
  final bool safeArea;
  final bool dismissKeyboard;
  final bool? resizeToAvoidBottomInset;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: appBar,
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      body: safeArea ? SafeArea(child: _content(context)) : _content(context));
  Widget _content(BuildContext context) => dismissKeyboard
      ? GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: body)
      : body;
}
