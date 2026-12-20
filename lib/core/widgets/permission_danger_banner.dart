import 'package:flutter/material.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/theme/index.dart';

import 'app_gap.dart';
import 'app_text.dart';

/// Compact alert banner for HomeScreen / MainShell when required Android
/// permissions (notifications, muted channels, exact alarms, or battery
/// optimization) are not granted.
class HomePermissionBanner extends StatelessWidget {
  const HomePermissionBanner({super.key});

  Future<void> _handleTap(
    BuildContext context,
    List<PermissionIssue> issues,
  ) async {
    if (issues.length == 1) {
      await AndroidReliabilityService.instance.resolveIssue(issues.first.kind);
      await NotificationService.instance.reconcile(force: true);
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const AppGap.lg(),
              AppText.title.ink('Reminder permissions', size: 19),
              const AppGap.xs(),
              AppText.bodySmall.muted(
                'Grant these permissions so your pill and water reminders always ring on time.',
              ),
              const AppGap.lg(),
              const PermissionDangerZone(scope: PermissionScope.all),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<AndroidReliabilityStatus>(
        valueListenable: AndroidReliabilityService.instance.statusNotifier,
        builder: (context, status, _) {
          final issues = status.issuesFor(PermissionScope.all);
          if (issues.isEmpty) return const SizedBox.shrink();

          final hasCritical = issues.any((i) => i.isCritical);
          final bgColor =
              hasCritical ? AppColors.dangerTint : AppColors.warmTint;
          final accentColor = hasCritical ? AppColors.danger : AppColors.warm;
          final primaryIssue = issues.first;

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Material(
              color: bgColor,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: () => _handleTap(context, issues),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          hasCritical
                              ? Icons.notifications_off_rounded
                              : Icons.warning_amber_rounded,
                          color: accentColor,
                          size: 20,
                        ),
                      ),
                      const AppGap.horizontal(12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText.bodySmall.ink.bold(
                              issues.length == 1
                                  ? primaryIssue.title
                                  : '${issues.length} permissions needed',
                            ),
                            const AppGap.xs(),
                            AppText.caption(
                              issues.length == 1
                                  ? primaryIssue.description
                                  : 'Tap to review & enable reliable reminders.',
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                      const AppGap.horizontal(8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: AppText.label.white.bold(
                          issues.length == 1
                              ? primaryIssue.actionLabel
                              : 'Fix now',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
}

/// Clean Danger Zone card shown inside Water / Medicine / Notification settings
/// and Add Medicine screen whenever any relevant permission is not granted.
/// Renders nothing when all required permissions are granted.
class PermissionDangerZone extends StatelessWidget {
  const PermissionDangerZone({
    super.key,
    this.scope = PermissionScope.all,
    this.compact = false,
  });

  final PermissionScope scope;
  final bool compact;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<AndroidReliabilityStatus>(
        valueListenable: AndroidReliabilityService.instance.statusNotifier,
        builder: (context, status, _) {
          final issues = status.issuesFor(scope);
          if (issues.isEmpty) return const SizedBox.shrink();

          final hasCritical = issues.any((i) => i.isCritical);
          final accent = hasCritical ? AppColors.danger : AppColors.warm;
          final bg = hasCritical ? AppColors.dangerTint : AppColors.warmTint;

          return Container(
            width: double.infinity,
            padding: EdgeInsets.all(compact ? 12 : 15),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(compact ? 16 : 20),
              border: Border.all(
                color: accent.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.gpp_maybe_rounded,
                      color: accent,
                      size: compact ? 17 : 19,
                    ),
                    const AppGap.horizontal(7),
                    AppText.label(
                      'DANGER ZONE · PERMISSIONS REQUIRED',
                      color: accent,
                      weight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ],
                ),
                const AppGap.sm(),
                for (var i = 0; i < issues.length; i++) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Divider(
                        height: 1,
                        color: accent.withValues(alpha: 0.18),
                      ),
                    ),
                  _IssueRow(
                    issue: issues[i],
                    compact: compact,
                  ),
                ],
              ],
            ),
          );
        },
      );
}

class _IssueRow extends StatelessWidget {
  const _IssueRow({
    required this.issue,
    required this.compact,
  });

  final PermissionIssue issue;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = issue.isCritical ? AppColors.danger : AppColors.warm;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.bodySmall.ink.bold(issue.title),
              if (!compact) ...[
                const AppGap.xs(),
                AppText.caption(
                  issue.description,
                  color: AppColors.ink.withValues(alpha: 0.78),
                ),
              ],
            ],
          ),
        ),
        const AppGap.horizontal(10),
        TextButton(
          style: TextButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: AppColors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () async {
            await AndroidReliabilityService.instance.resolveIssue(issue.kind);
            await NotificationService.instance.reconcile(force: true);
          },
          child: Text(
            issue.actionLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
