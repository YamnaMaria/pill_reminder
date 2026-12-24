import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pill_reminder/core/index.dart';
import 'package:pill_reminder/core/notifications/android_reliability_service.dart';
import '../../domain/water_tracker.dart';
import '../widgets/water_settings_dialog.dart';

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> {
  final _tracker = WaterTracker.instance;
  final _store = AppStore.instance;

  double _serving = 1.0;
  bool _isScrolling = false;
  bool _orbVisible = true;
  final GlobalKey _orbVisibilityKey = GlobalKey();

  void _updateOrbVisibility() {
    final renderObject = _orbVisibilityKey.currentContext?.findRenderObject();
    if (!mounted || renderObject is! RenderBox || !renderObject.hasSize) return;
    final top = renderObject.localToGlobal(Offset.zero).dy;
    final bottom = top + renderObject.size.height;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final visible = bottom > 0 && top < viewportHeight;
    if (visible != _orbVisible) setState(() => _orbVisible = visible);
  }

  List<double> get _servingOptions {
    return _tracker.unit == WaterUnit.glasses
        ? const [0.5, 1.0, 2.0]
        : const [150, 250, 500];
  }

  double get _normalizedServing {
    final options = _servingOptions;

    return options.contains(_serving) ? _serving : options[1];
  }

  Future<void> _showWaterSettings() async {
    final saved = await AppDialog.show<bool>(
      context,
      barrierDismissible: false,
      builder: (_) => WaterSettingsDialog(
        tracker: _tracker,
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        _serving = _servingOptions[1];
      });

      _store.notifyUpdated();
    }
  }

  void _addWater() {
    final serving = _normalizedServing;

    if (_tracker.unit == WaterUnit.glasses) {
      _tracker.addGlasses(serving);
    } else {
      _tracker.addMilliliters(serving.toInt());
    }
  }

  Future<void> _confirmUndo() async {
    final entries = _tracker.entries;

    if (entries.isEmpty) return;

    final amount = _tracker.entryMl(entries.first);

    final confirmed = await AppDialog.confirm(
      context,
      title: 'Undo last water intake?',
      message: 'Remove the most recent intake ($amount ml) from today?',
      cancel: 'Keep it',
      confirm: 'Undo intake',
    );

    if (confirmed == true && mounted) {
      await _tracker.undoLastWater();
    }
  }

  Future<void> _confirmReset() async {
    if (_tracker.entries.isEmpty && _tracker.amountMl == 0) {
      return;
    }

    final confirmed = await AppDialog.confirm(
      context,
      title: 'Reset today’s water?',
      message: 'This will clear today’s total and all water entries. '
          'This action cannot be undone.',
      confirm: 'Reset today',
    );

    if (confirmed == true && mounted) {
      await _tracker.resetToday();
    }
  }

  Widget _buildProgressCard({
    required double progress,
    required bool isGlasses,
  }) {
    return AppCard.luxe(
      gradient: AppGradients.waterHero,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.mauve,
                  shape: BoxShape.circle,
                ),
              ),
              const AppGap.horizontal(8),
              AppText.label.mauve.heavy(
                'TODAY’S HYDRATION',
                letterSpacing: 1.5,
              ),
            ],
          ),

          const AppGap.vertical(12),

          // Smooth animated gradient progress ring.
          SizedBox(
            key: _orbVisibilityKey,
            height: 155,
            width: 155,
            child: Stack(
              alignment: Alignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: progress,
                  ),
                  duration: const Duration(milliseconds: 1200),
                  curve: Curves.easeInOutCubic,
                  builder: (context, animatedProgress, child) {
                    return SizedBox(
                      height: 155,
                      width: 155,
                      child: CircularProgressIndicator(
                        value: animatedProgress,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.12),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    );
                  },
                ),
                AnimatedOrb(
                  size: 145,
                  progress: progress,
                  motionEnabled: !_isScrolling && _orbVisible,
                ),
              ],
            ),
          ),

          const AppGap.vertical(10),

          AppText.display.ink(
            _tracker.consumedText,
          ),

          const AppGap.vertical(2),

          AppText.helper.muted(
            'of ${_tracker.goalText} daily goal',
          ),

          const AppGap.vertical(15),

          // Consumed and remaining.
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.label.muted.heavy(
                      'CONSUMED',
                      letterSpacing: 1,
                    ),
                    const AppGap.xs(),
                    AppText.cardTitle(
                      _tracker.consumedText,
                      size: 14,
                    ),
                  ],
                ),
              ),
              Container(
                height: 30,
                width: 1,
                color: AppColors.line,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppText.label.muted.heavy(
                      'REMAINING',
                      letterSpacing: 1,
                    ),
                    const AppGap.xs(),
                    AppText.cardTitle(
                      _tracker.remainingText,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const AppGap.vertical(10),

          AppText.helper.muted(
            '${(progress * 100).round()}% of your daily intention',
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAdd({
    required bool isGlasses,
    required double serving,
  }) {
    final options = _servingOptions;

    return AppCard.luxe(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppText.cardTitle(
                'Quick add',
                size: 14,
              ),
              AppText.label.mauve.heavy(
                isGlasses ? 'GLASSES' : 'MILLILITERS',
                letterSpacing: 1,
              ),
            ],
          ),
          const AppGap.vertical(4),
          AppText.helper.muted(
            isGlasses
                ? '${_tracker.glassSizeText} per glass'
                : 'Choose your water amount',
          ),
          const AppGap.vertical(11),
          Row(
            children: [
              for (var i = 0; i < options.length; i++) ...[
                Expanded(
                  child: AppChip(
                    label: isGlasses
                        ? WaterFormat.glasses(options[i])
                        : '${options[i].toInt()} ml',
                    selected: serving == options[i],
                    onSelected: (_) {
                      setState(() {
                        _serving = options[i];
                      });
                    },
                    selectedColor: AppColors.lilac,
                    backgroundColor: AppColors.canvas,
                    selectedBorderColor: AppColors.mauve,
                    selectedTextColor: AppColors.primary,
                    textColor: AppColors.ink,
                    fontSize: 12,
                    unselectedWeight: FontWeight.w700,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 10,
                    ),
                  ),
                ),
                if (i < options.length - 1) const AppGap.horizontal(8),
              ],
            ],
          ),
          const AppGap.vertical(10),
          AppButton.primary(
            isGlasses
                ? 'Add ${WaterFormat.glasses(serving)}'
                : 'Add ${serving.toInt()} ml',
            gradient: AppGradients.waterAction,
            radius: 14,
            fontSize: 12,
            onPressed: _addWater,
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingSettings({
    required bool isGlasses,
  }) {
    return AppCard.luxe(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 11,
      ),
      child: Row(
        children: [
          AppIcon.box(
            Icons.water_drop_outlined,
            boxSize: 37,
            size: 19,
            color: AppColors.mauve,
            background: AppColors.lilac,
            radius: 12,
          ),
          const AppGap.horizontal(11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.cardTitle(
                  'Water settings',
                  size: 12,
                ),
                const AppGap.xs(),
                AppText.helper.muted(
                  isGlasses
                      ? 'Glasses · ${_tracker.glassSizeText}'
                      : 'Milliliters · Custom daily goal',
                ),
              ],
            ),
          ),
          AppButton.secondary(
            'Edit',
            foregroundColor: AppColors.mauve,
            onPressed: _showWaterSettings,
          ),
        ],
      ),
    );
  }

  Widget _buildIntakeHistory(
    List<Map<String, dynamic>> entries,
  ) {
    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: AppSectionHeader(
                'Today’s intake',
                subtitle: 'Your hydration journey',
              ),
            ),
            if (entries.isNotEmpty)
              AppButton.secondary(
                'Undo',
                icon: Icons.undo_rounded,
                iconSize: 15,
                foregroundColor: AppColors.mauve,
                onPressed: _confirmUndo,
              ),
            PopupMenuButton<String>(
              tooltip: 'More actions',
              onSelected: (value) {
                if (value == 'reset') {
                  _confirmReset();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'reset',
                  child: Row(
                    children: [
                      const Icon(
                        Icons.restart_alt_rounded,
                        size: 18,
                      ),
                      const AppGap.horizontal(9),
                      AppText.body('Reset today'),
                    ],
                  ),
                ),
              ],
              icon: const Icon(
                Icons.more_horiz_rounded,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        const AppGap.vertical(10),
        AppCard.luxe(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 12,
          ),
          child: entries.isEmpty
              ? const AppEmptyState(
                  icon: Icons.water_drop_outlined,
                  title: 'Your journey starts with a sip',
                  message: 'Your water entries will appear here.',
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const AppDivider(height: 15),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    final glasses = _tracker.entryGlasses(entry);
                    return AppTile(
                      padding: EdgeInsets.zero,
                      title: 'Water intake',
                      titleSize: 11,
                      subtitle: formatEntryTime(context, entry['time']),
                      subtitleSize: 10,
                      leading: AppIcon.box(
                        Icons.water_drop_rounded,
                        boxSize: 36,
                        size: 17,
                        color: AppColors.mauve,
                        background: AppColors.lilac,
                        radius: 12,
                      ),
                      trailing: AppText.label.primary.heavy(
                        glasses != null
                            ? '${WaterFormat.glasses(glasses)} · ${_tracker.entryMl(entry)} ml'
                            : '${_tracker.entryMl(entry)} ml',
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store.waterScreenChanges,
      builder: (context, _) {
        final isGlasses = _tracker.unit == WaterUnit.glasses;
        final serving = _normalizedServing;

        final progress = _tracker.progress.clamp(0.0, 1.0).toDouble();

        final entries = _tracker.entries;
        WidgetsBinding.instance.addPostFrameCallback((_) => _updateOrbVisibility());

        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            final scrolling = notification is ScrollStartNotification ||
                notification is ScrollUpdateNotification;
            if (scrolling != _isScrolling) {
              setState(() => _isScrolling = scrolling);
            }
            if (notification is ScrollEndNotification && _isScrolling) {
              setState(() => _isScrolling = false);
            }
            _updateOrbVisibility();
            return false;
          },
          child: AppPadding.screen(
            child: ListView(
            children: [
              AppPageHeader(
                title: 'Hydration',
                subtitle: 'A little more water, a little more balance.',
                actionIcon: Icons.tune_rounded,
                onAction: _showWaterSettings,

              ),

              const AppGap.vertical(12),

              // Reminder reliability warning.
              if (_store.preferences['waterReminders'] ?? true)
                ValueListenableBuilder<AndroidReliabilityStatus>(
                  valueListenable:
                      AndroidReliabilityService.instance.statusNotifier,
                  builder: (_, status, __) {
                    if (!status.hasIssuesFor(PermissionScope.water)) {
                      return const SizedBox.shrink();
                    }

                    return const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: PermissionDangerZone(
                        scope: PermissionScope.water,
                        compact: true,
                      ),
                    );
                  },
                ),

              _buildProgressCard(
                progress: progress,
                isGlasses: isGlasses,
              ),

              const AppGap.vertical(12),

              _buildQuickAdd(
                isGlasses: isGlasses,
                serving: serving,
              ),

              const AppGap.vertical(10),

              _buildTrackingSettings(
                isGlasses: isGlasses,
              ),

              const AppGap.vertical(19),

              _buildIntakeHistory(entries),

              const AppGap.xxl(),
            ],
          ),
          ),
        );
      },
    );
  }
}
