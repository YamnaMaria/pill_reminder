
import 'package:flutter/material.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';
import 'package:pill_reminder/features/health/domain/bmi_calculator.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

enum _HeightUnit { cm, feetInches }

enum _WeightUnit { kg, lb }

abstract final class _Health {
  static const minHeightCm = 90.0;
  static const maxHeightCm = 250.0;
  static const minWeightKg = 25.0;
  static const maxWeightKg = 300.0;

  static const cmPerInch = 2.54;
  static const inchesPerFoot = 12.0;
  static const kgPerLb = 0.45359237;

  static const pagePadding = EdgeInsets.fromLTRB(20, 12, 20, 120);
  static const radius = 24.0;
}

class _HealthScreenState extends State<HealthScreen> {
  final _store = AppStore.instance;

  final _heightCm = TextEditingController();
  final _heightFt = TextEditingController();
  final _heightIn = TextEditingController();
  final _weight = TextEditingController();

  _HeightUnit _heightUnit = _HeightUnit.feetInches;
  _WeightUnit _weightUnit = _WeightUnit.kg;

  List<TextEditingController> get _controllers => [
    _heightCm,
    _heightFt,
    _heightIn,
    _weight,
  ];

  @override
  void initState() {
    super.initState();

    if (_store.hasHeightEntry) {
      _heightCm.text = _store.heightCm.toStringAsFixed(1);
    }

    if (_store.hasWeightEntry) {
      _weight.text = _store.weightKg.toStringAsFixed(1);
    }

    for (final controller in _controllers) {
      controller.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.removeListener(_refresh);
      controller.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _store,
    builder: (context, _) {
      final hasProfile =
          _store.hasHeightEntry && _store.hasWeightEntry;

      final bmi = hasProfile ? _computeSavedBmi() : null;

      return Scaffold(
        backgroundColor: AppColors.canvas,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.canvas,
                        AppColors.blueMist,
                        AppColors.lilac,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 150,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _WellnessWavePainter(),
                  ),
                ),
              ),
              ListView(
                padding: _Health.pagePadding,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (Navigator.of(context).canPop())
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.ink,
                          ),
                        ),
                      const Expanded(
                        child: AppPageHeader(
                          title: 'Understand your BMI.',
                          subtitle: 'Track your measurements and wellness.',
                          actionIcon: null,
                        ),
                      ),
                    ],
                  ),
                  const AppGap.xxl(),
                  _heroCard(bmi),
                  const AppGap.vertical(25),
                  const AppSectionHeader('Your measurements'),
                  const AppGap.vertical(10),
                  _measurementCard(),
                  const AppGap.vertical(18),
                  _healthyRangeCard(bmi),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  BmiMetrics _computeSavedBmi() => BmiCalculator.compute(
    weightKg: _store.weightKg,
    heightCm: _store.heightCm,
    age: _store.age,
    gender: _store.gender,
    activityLevel: _store.activityLevel,
  );

  // BMI overview hero

  Widget _heroCard(BmiMetrics? bmi) {
    final value = bmi?.bmi ?? 0;
    final progress = ((value - 15) / 25).clamp(0.0, 1.0).toDouble();

    return AppCard.luxe(
      gradient: AppGradients.insightsHero,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              AppIcon.box(
                Icons.favorite_rounded,
                boxSize: 34,
                size: 17,
                color: AppColors.aquaBright,
                background: AppColors.white24,
              ),
              const AppGap.horizontal(9),
              AppText.label.white.heavy(
                'YOUR BMI OVERVIEW',
                letterSpacing: 1.4,
              ),
              const Spacer(),
              if (bmi != null) _statusPill(bmi.zoneLabel, bmi.zoneColor),
            ],
          ),
          const AppGap.vertical(23),
          if (bmi == null)
            _emptyHero()
          else
            _bmiGauge(bmi, progress),
          const AppGap.vertical(20),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: AppColors.white24,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.insights_rounded,
                  color: AppColors.aquaBright,
                  size: 19,
                ),
                const AppGap.horizontal(9),
                Expanded(
                  child: AppText.caption.white(
                    bmi == null
                        ? 'Add your height and weight to discover your BMI.'
                        : _suggestion(bmi.bmi),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyHero() => Column(
    children: [
      AppText.display.white.heavy('--'),
      const AppGap.vertical(5),
      AppText.bodySmall.white70('Your BMI will appear here'),
      const AppGap.vertical(18),
      SizedBox(
        height: 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: const ColoredBox(
            color: AppColors.white24,
          ),
        ),
      ),
    ],
  );

  Widget _bmiGauge(BmiMetrics bmi, double progress) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => SizedBox(
        width: 174,
        height: 174,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: animated,
                strokeWidth: 11,
                strokeCap: StrokeCap.round,
                backgroundColor: AppColors.white24,
                valueColor: const AlwaysStoppedAnimation(
                  AppColors.aquaBright,
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText.caption.white70('YOUR BMI'),
                AppText.display.white.heavy(
                  bmi.bmi.toStringAsFixed(1),
                  size: 39,
                ),
                AppText.label.white70('kg/m²'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 11,
      vertical: 6,
    ),
    decoration: BoxDecoration(
      color: AppColors.white24,
      borderRadius: BorderRadius.circular(30),
    ),
    child: AppText.caption.white.heavy(label),
  );

  // Gradient outlined section card

  Widget _sectionCard(Widget child) => Container(
    padding: const EdgeInsets.all(1.2),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.violet.withValues(alpha: 0.55),
          AppColors.blueStrong.withValues(alpha: 0.45),
          AppColors.water.withValues(alpha: 0.35),
        ],
      ),
      borderRadius: BorderRadius.circular(_Health.radius),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(_Health.radius - 1),
      child: child,
    ),
  );

  // Measurement editor

  Widget _measurementCard() {
    final preview = _previewBmi();

    return _sectionCard(
      AppCard.luxe(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppIcon.box(
                  Icons.height_rounded,
                  boxSize: 38,
                  size: 19,
                  color: AppColors.violet,
                  background: AppColors.lilac,
                ),
                const AppGap.horizontal(10),
                AppText.cardTitle('Height'),
              ],
            ),
            const AppGap.vertical(12),
            _heightFields(),
            const AppGap.vertical(10),
            _Segmented<_HeightUnit>(
              options: const {
                _HeightUnit.cm: 'Centimeters',
                _HeightUnit.feetInches: 'Feet + Inches',
              },
              selected: _heightUnit,
              selectedColor: AppColors.violet,
              trackColor: AppColors.lilac,
              onChanged: _setHeightUnit,
            ),
            const AppGap.vertical(20),
            AppDivider(height: 1),
            const AppGap.vertical(17),
            Row(
              children: [
                AppIcon.box(
                  Icons.monitor_weight_outlined,
                  boxSize: 38,
                  size: 19,
                  color: AppColors.waterDeep,
                  background: AppColors.ice,
                ),
                const AppGap.horizontal(10),
                AppText.cardTitle('Weight'),
              ],
            ),
            const AppGap.vertical(12),
            AppTextField.number(
              controller: _weight,
              label: 'Current weight',
              suffixText: _weightUnit == _WeightUnit.kg ? 'kg' : 'lb',
              decimal: true,
            ),
            const AppGap.vertical(10),
            _Segmented<_WeightUnit>(
              options: const {
                _WeightUnit.kg: 'Kilograms',
                _WeightUnit.lb: 'Pounds',
              },
              selected: _weightUnit,
              selectedColor: AppColors.blueStrong,
              trackColor: AppColors.blueMist,
              onChanged: _setWeightUnit,
            ),
            const AppGap.vertical(20),
            if (preview != null) ...[
              _previewCard(preview),
              const AppGap.vertical(15),
            ],
            AppButton.primary(
              'Save measurements',
              icon: Icons.check_rounded,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _heightFields() => _heightUnit == _HeightUnit.cm
      ? AppTextField.number(
    controller: _heightCm,
    label: 'Your height',
    suffixText: 'cm',
    decimal: true,
  )
      : Row(
    children: [
      Expanded(
        child: AppTextField.number(
          controller: _heightFt,
          label: 'Feet',
          hint: '5',
          suffixText: 'ft',
          decimal: false,
        ),
      ),
      const AppGap.horizontal(12),
      Expanded(
        child: AppTextField.number(
          controller: _heightIn,
          label: 'Inches',
          suffixText: 'in',
          hint: '5',
          decimal: true,
        ),
      ),
    ],
  );

  Widget _previewCard(BmiMetrics bmi) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.ice,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(
        color: AppColors.water.withValues(alpha: 0.5),
      ),
    ),
    child: Row(
      children: [
        Icon(
          Icons.auto_graph_rounded,
          color: AppColors.waterDeep,
          size: 20,
        ),
        const AppGap.horizontal(9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.caption.muted('LIVE BMI PREVIEW'),
              AppText.bodySmall.ink.heavy(
                'Your BMI is ${bmi.bmi.toStringAsFixed(1)}',
              ),
            ],
          ),
        ),
        AppText.label.color(bmi.zoneColor).heavy(bmi.zoneLabel),
      ],
    ),
  );

  // Healthy weight information

  Widget _healthyRangeCard(BmiMetrics? bmi) => _sectionCard(
    AppCard.luxe(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon.box(
                Icons.favorite_border_rounded,
                boxSize: 38,
                size: 19,
                color: AppColors.teal,
                background: AppColors.mintMist,
              ),
              const AppGap.horizontal(10),
              Expanded(
                child: AppText.cardTitle('Healthy weight range'),
              ),
            ],
          ),
          const AppGap.vertical(14),
          if (bmi == null)
            AppText.bodySmall.muted(
              'Save your measurements to calculate your healthy weight range.',
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: _rangeValue(
                    'Minimum',
                    '${bmi.minHealthyKg.toStringAsFixed(1)} kg',
                    AppColors.waterDeep,
                  ),
                ),
                Expanded(
                  child: _rangeValue(
                    'Maximum',
                    '${bmi.maxHealthyKg.toStringAsFixed(1)} kg',
                    AppColors.violet,
                  ),
                ),
              ],
            ),
            const AppGap.vertical(14),
            AppDivider(height: 1),
            const AppGap.vertical(11),
            AppText.caption.muted(
              'BMI is a general screening measure, not a complete assessment of health.',
            ),
          ],
        ],
      ),
    ),
  );

  Widget _rangeValue(String label, String value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText.caption.muted(label),
      const AppGap.vertical(5),
      AppText.title.color(color).heavy(value),
    ],
  );

  // Unit conversion

  void _setHeightUnit(_HeightUnit unit) {
    final cm = _readHeightCm();

    if (cm != null && cm > 0) {
      final totalInches = cm / _Health.cmPerInch;
      final feet = (totalInches / _Health.inchesPerFoot).floor();

      _heightCm.text = cm.toStringAsFixed(1);
      _heightFt.text = feet.toString();
      _heightIn.text =
          (totalInches - feet * _Health.inchesPerFoot).toStringAsFixed(1);
    }

    setState(() => _heightUnit = unit);
  }

  void _setWeightUnit(_WeightUnit unit) {
    final kg = _readWeightKg();

    if (kg != null && kg > 0) {
      final value = unit == _WeightUnit.kg ? kg : kg / _Health.kgPerLb;
      _weight.text = value.toStringAsFixed(1);
    }

    setState(() => _weightUnit = unit);
  }

  // BMI calculation and validation

  BmiMetrics? _previewBmi() {
    final heightCm = _readHeightCm();
    final weightKg = _readWeightKg();

    if (!_isValid(heightCm, weightKg)) return null;

    return BmiCalculator.compute(
      weightKg: weightKg!,
      heightCm: heightCm!,
      age: _store.age,
      gender: _store.gender,
      activityLevel: _store.activityLevel,
    );
  }

  bool _isValid(double? heightCm, double? weightKg) =>
      heightCm != null &&
          weightKg != null &&
          heightCm.isFinite &&
          weightKg.isFinite &&
          heightCm >= _Health.minHeightCm &&
          heightCm <= _Health.maxHeightCm &&
          weightKg >= _Health.minWeightKg &&
          weightKg <= _Health.maxWeightKg;

  double? _readHeightCm() {
    if (_heightUnit == _HeightUnit.cm) {
      return double.tryParse(_heightCm.text.trim());
    }

    final feet = double.tryParse(_heightFt.text.trim());
    if (feet == null) return null;

    final inches = double.tryParse(_heightIn.text.trim()) ?? 0;

    if (feet < 0 || inches < 0 || inches >= 12) return null;

    return (feet * _Health.inchesPerFoot + inches) * _Health.cmPerInch;
  }

  double? _readWeightKg() {
    final value = double.tryParse(_weight.text.trim());
    if (value == null) return null;

    return _weightUnit == _WeightUnit.kg
        ? value
        : value * _Health.kgPerLb;
  }

  Future<void> _save() async {
    final heightCm = _readHeightCm();
    final weightKg = _readWeightKg();

    if (!_isValid(heightCm, weightKg)) {
      AppToast.error(context, 'Please enter valid measurements.');
      return;
    }

    try {
      await _store.updateHealthProfile(
        newHeightCm: heightCm!,
        newWeightKg: weightKg!,
        recordWeightEntry: weightKg != _store.weightKg,
      );

      if (!mounted) return;

      FocusScope.of(context).unfocus();
      AppToast.show(context, 'Measurements saved successfully.');
    } catch (_) {
      if (mounted) {
        AppToast.error(context, 'Could not save your measurements.');
      }
    }
  }

  String _suggestion(double bmi) {
    if (bmi < 18.5) {
      return 'Your BMI is below the usual healthy range. Consider discussing your nutrition with a healthcare professional.';
    }

    if (bmi >= 25) {
      return 'Your BMI is above the usual healthy range. A healthcare professional can help assess your overall health.';
    }

    return 'Your BMI is within the usual healthy range. Keep building balanced, healthy habits.';
  }
}

// Reusable segmented unit selector

class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.selectedColor,
    required this.trackColor,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final Color selectedColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: trackColor,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Row(
      children: [
        for (final option in options.entries)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(option.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: option.key == selected
                      ? selectedColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: AppText.label
                    .color(
                  option.key == selected
                      ? AppColors.white
                      : AppColors.muted,
                )
                    .heavy(option.value),
              ),
            ),
          ),
      ],
    ),
  );
}

class _WellnessWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final first = Path()
      ..moveTo(0, size.height * 0.45)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.05,
        size.width * 0.65,
        size.height * 0.45,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.75,
        size.width,
        size.height * 0.30,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final second = Path()
      ..moveTo(0, size.height * 0.70)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.30,
        size.width,
        size.height * 0.65,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      first,
      Paint()..color = AppColors.lilac.withValues(alpha: 0.45),
    );

    canvas.drawPath(
      second,
      Paint()..color = AppColors.ice.withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
