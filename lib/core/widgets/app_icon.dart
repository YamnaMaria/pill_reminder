import 'package:flutter/widgets.dart';

class AppIcon extends StatelessWidget {
  const AppIcon(this.icon,
      {super.key,
      this.size = 24,
      this.color,
      this.background,
      this.padding = 8,
      this.radius = 12});
  final IconData icon;
  final double size;
  final Color? color;
  final Color? background;
  final double padding;
  final double radius;
  @override
  Widget build(BuildContext context) => Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(radius)),
      child: Icon(icon, size: size, color: color));
}
