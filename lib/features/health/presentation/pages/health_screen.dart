import 'package:flutter/material.dart';
import 'package:pill_reminder/core/state/app_store.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

/// Minimal health profile: height and weight are persisted; BMI is derived.
class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});
  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  final _store = AppStore.instance;
  late final TextEditingController _height;
  late final TextEditingController _weight;
  bool _feet = false;
  bool _pounds = false;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _height = TextEditingController(
        text: _store.hasHeightEntry ? _store.heightCm.toStringAsFixed(1) : '');
    _weight = TextEditingController(
        text: _store.hasWeightEntry ? _store.weightKg.toStringAsFixed(1) : '');
  }

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  double? get _heightCm {
    final v = double.tryParse(_height.text.trim());
    if (v == null) return null;
    return _feet ? v * 30.48 : v;
  }

  double? get _weightKg {
    final v = double.tryParse(_weight.text.trim());
    if (v == null) return null;
    return _pounds ? v * 0.45359237 : v;
  }

  Future<void> _save() async {
    final h = _heightCm, w = _weightKg;
    if (h == null ||
        w == null ||
        !h.isFinite ||
        !w.isFinite ||
        h < 90 ||
        h > 250 ||
        w < 25 ||
        w > 300) {
      AppToast.error(
          context, 'Enter a valid height (90–250 cm) and weight (25–300 kg).');
      return;
    }
    setState(() => _saving = true);
    try {
      await _store.updateHealthProfile(newHeightCm: h, newWeightKg: w);
      if (mounted) AppToast.show(context, 'Health information saved.');
    } catch (_) {
      if (mounted) AppToast.error(context, 'Could not save your information.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.canvas,
        body: FlowingBackground(
            child: SafeArea(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 16, 22, 34),
                    children: [
              AppPageHeader(
                  title: 'Health',
                  subtitle: 'Your height, weight and current BMI.'),
              const AppGap.lg(),
              AppCard.tinted(
                  color: AppColors.ice,
                  child: ListenableBuilder(
                      listenable: _store,
                      builder: (context, _) {
                        final bmi = _store.bmi;
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText.label('CURRENT BMI'),
                              const AppGap.xs(),
                              AppText.display(
                                  bmi == null ? '—' : bmi.toStringAsFixed(1)),
                              AppText.caption(bmi == null
                                  ? 'Save your height and weight to calculate BMI.'
                                  : 'Calculated from your saved measurements.')
                            ]);
                      })),
              const AppGap.lg(),
              Row(children: [
                Expanded(child: AppText.cardTitle('Height')),
                SegmentedButton<bool>(segments: const [
                  ButtonSegment(value: false, label: Text('cm')),
                  ButtonSegment(value: true, label: Text('ft'))
                ], selected: {
                  _feet
                }, onSelectionChanged: (v) => setState(() => _feet = v.first))
              ]),
              const AppGap.xs(),
              AppTextField.number(
                  controller: _height,
                  label: _feet ? 'Height in feet' : 'Height in centimetres',
                  suffixText: _feet ? 'ft' : 'cm',
                  decimal: true),
              const AppGap.md(),
              Row(children: [
                Expanded(child: AppText.cardTitle('Weight')),
                SegmentedButton<bool>(segments: const [
                  ButtonSegment(value: false, label: Text('kg')),
                  ButtonSegment(value: true, label: Text('lb'))
                ], selected: {
                  _pounds
                }, onSelectionChanged: (v) => setState(() => _pounds = v.first))
              ]),
              const AppGap.xs(),
              AppTextField.number(
                  controller: _weight,
                  label: _pounds ? 'Weight in pounds' : 'Weight in kilograms',
                  suffixText: _pounds ? 'lb' : 'kg',
                  decimal: true),
              const AppGap.lg(),
              AppButton.primary(_saving ? 'Saving…' : 'Save health information',
                  onPressed: _saving ? null : _save),
            ]))),
      );
}
