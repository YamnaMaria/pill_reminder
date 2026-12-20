import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/index.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onTap});

  final String title;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Row(
          children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
            if (action != null)
              GestureDetector(
                onTap: onTap,
                child: Text(action!, style: AppTypography.bodySmall.copyWith(color: AppColors.mauve, fontWeight: FontWeight.w700)),
              ),
          ],
        ),
      );
}
