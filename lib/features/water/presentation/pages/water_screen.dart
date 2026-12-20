import 'package:flutter/material.dart';
import 'package:pill_reminder/core/formatters/water_format.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/utils/date_keys.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/water_tracker.dart';
import '../widgets/water_settings_dialog.dart';

/// Quick-add serving presets. Both lists have the same length, so one
/// selected index maps to a valid preset in either unit.
abstract final class _Servings {
  static const glasses = <double>[0.5, 1, 1.5, 2];
  static const milliliters = <int>[150, 250, 350, 500];
  static const defaultIndex = 1;
}

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> {
  final _tracker = WaterTracker.instance;
  final _store = AppStore.instance;

  int _selectedIndex = _Servings.defaultIndex;

  bool get _isGlasses => _tracker.unit == WaterUnit.glasses;

  int get _safeIndex => _selectedIndex.clamp(0, _Servings.glasses.length - 1);

  String _servingLabel(int index) => _isGlasses
      ? WaterFormat.glasses(_Servings.glasses[index])
      : '${_Servings.milliliters[index]} ml';

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  void _addSelectedServing() {
    if (_isGlasses) {
      _tracker.addGlasses(_Servings.glasses[_safeIndex]);
    } else {
      _tracker.addMilliliters(_Servings.milliliters[_safeIndex]);
    }
  }

  Future<void> _showWaterSettings() async {
    final saved = await AppDialog.show<bool>(
      context,
      barrierDismissible: false,
      builder: (_) => WaterSettingsDialog(tracker: _tracker),
    );
    // Notify only after the dialog route and its controllers are disposed.
    if (saved == true && mounted) {
      _store.notifyUpdated();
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
    if (confirmed) await _tracker.undoLastWater();
  }

  Future<void> _confirmReset() async {
    if (_tracker.entries.isEmpty && _tracker.amountMl == 0) return;

    final confirmed = await AppDialog.confirm(
      context,
      title: 'Reset today’s water?',
      message:
      'This will clear today’s total and all water entries. This action cannot be undone.',
      confirm: 'Reset today',
    );
    if (confirmed) await _tracker.resetToday();
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _store,
    builder: (context, _) {
      return AppPadding.screen(
        child: ListView(
          children: [
            AppPageHeader(
              title: 'Hydration',
              subtitle: 'A little more water, a little more balance.',
              onAction: _showWaterSettings,
            ),
            const AppGap.xxl(),
            _buildHeroCard(),
            const AppGap.vertical(18),
            _buildTrackingCard(),
            const AppGap.vertical(25),
            _buildQuickAdd(),
            const AppGap.vertical(25),
            _buildTodayIntake(),
          ],
        ),
      );
    },
  );

  Widget _buildHeroCard() {
    final progress = _tracker.progress;

    return AppCard.luxe(
      gradient: AppGradients.waterHero,
      child: Column(
        children: [
          AppText.label.mauve.heavy('TODAY’S HYDRATION', letterSpacing: 2),
          const AppGap.vertical(17),
          AnimatedOrb(size: 205, progress: progress),
          const AppGap.vertical(15),
          AppText.display.ink(_tracker.consumedText),
          AppText.helper.muted('of ${_tracker.goalText} goal'),
          const AppGap.vertical(17),
          Row(
            children: [
              Expanded(
                child: AppProgress.linear(
                  value: progress,
                  height: 6,
                  borderRadius: 12,
                  backgroundColor: AppColors.white70,
                  color: AppColors.mauve,
                ),
              ),
              const AppGap.horizontal(10),
              AppText.label.primary.heavy('${(progress * 100).round()}%'),
            ],
          ),
          const AppGap.vertical(10),
          AppText.helper.muted('${_tracker.remainingText} to go'),
        ],
      ),
    );
  }

  Widget _buildTrackingCard() {
    return AppCard.luxe(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText.cardTitle('Tracking preference', size: 12),
                const AppGap.xs(),
                AppText.helper.muted(
                  _isGlasses
                      ? '${_tracker.glassSizeText} · Daily goal: ${_tracker.dailyGoalMl} ml'
                      : 'Milliliters · Daily goal: ${_tracker.dailyGoalMl} ml',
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

  Widget _buildQuickAdd() {
    final selectedLabel = _servingLabel(_safeIndex);
    final presetCount = _Servings.glasses.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader('Quick add'),
        AppCard.luxe(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.label.muted(
                _isGlasses ? 'Choose your serving' : 'Choose your pour',
              ),
              const AppGap.md(),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: List.generate(presetCount, (index) {
                  return AppChip(
                    label: _servingLabel(index),
                    selected: _safeIndex == index,
                    onSelected: (_) => setState(() => _selectedIndex = index),
                    selectedColor: AppColors.lilac,
                    backgroundColor: AppColors.canvas,
                    selectedBorderColor: AppColors.mauve,
                    selectedTextColor: AppColors.primary,
                    textColor: AppColors.muted,
                    fontSize: 11,
                    unselectedWeight: FontWeight.w800,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                  );
                }),
              ),
              const AppGap.vertical(17),
              AppButton.primary(
                'Add $selectedLabel',
                gradient: AppGradients.waterAction,
                radius: 17,
                fontSize: 12,
                onPressed: _addSelectedServing,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTodayIntake() {
    final entries = _tracker.entries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: AppSectionHeader('Today’s intake')),
            AppButton.secondary(
              'Undo',
              icon: Icons.undo_rounded,
              iconSize: 16,
              onPressed: entries.isEmpty ? null : _confirmUndo,
            ),
            PopupMenuButton<String>(
              tooltip: 'More water actions',
              onSelected: (value) {
                if (value == 'reset') _confirmReset();
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'reset',
                  child: Row(
                    children: [
                      const Icon(Icons.restart_alt_rounded, size: 18),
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
        AppCard.luxe(
          child: entries.isEmpty
              ? const AppEmptyState(
            icon: Icons.water_drop_outlined,
            title: 'No water logged yet',
            message:
            'Your water entries will appear here as you add them.',
          )
              : Column(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) const AppDivider(height: 20),
                _buildSipRow(entries[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSipRow(dynamic entry) {
    final glasses = _tracker.entryGlasses(entry);
    final ml = _tracker.entryMl(entry);

    // Glass mode shows glasses only; ml mode shows ml only.
    final value = _isGlasses && glasses != null
        ? WaterFormat.glasses(glasses)
        : '$ml ml';

    return _SipRow(
      time: formatEntryTime(context, entry['time']),
      value: value,
    );
  }
}

class _SipRow extends StatelessWidget {
  const _SipRow({required this.time, required this.value});

  final String time;
  final String value;

  static const _iconBoxSize = 38.0;
  static const _iconSize = 18.0;
  static const _iconRadius = 13.0;

  @override
  Widget build(BuildContext context) => AppTile(
    padding: EdgeInsets.zero,
    title: 'Water intake',
    titleSize: 11,
    subtitle: time,
    subtitleSize: 11,
    leading: AppIcon.box(
      Icons.water_drop_rounded,
      boxSize: _iconBoxSize,
      size: _iconSize,
      color: AppColors.mauve,
      background: AppColors.lilac,
      radius: _iconRadius,
    ),
    trailing: AppText.label.primary.heavy(value),
  );
}