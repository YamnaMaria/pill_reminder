import 'package:flutter/material.dart';
import 'package:pill_reminder/core/notifications/index.dart';
import 'package:pill_reminder/core/theme/index.dart';
import 'package:pill_reminder/core/widgets/index.dart';

import '../../domain/models/medicine_entry.dart';

class AddMedicineScreen extends StatefulWidget {
  const AddMedicineScreen({super.key, this.existingMedicine});

  final MedicineEntry? existingMedicine;

  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen>
    with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  final _nameKey = GlobalKey();
  final _dosageKey = GlobalKey();
  final _typeKey = GlobalKey();
  final _frequencyKey = GlobalKey();
  final _timesKey = GlobalKey();
  final _stockKey = GlobalKey();

  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _stockController;

  final _nameFocusNode = FocusNode();
  final _dosageFocusNode = FocusNode();
  final _stockFocusNode = FocusNode();

  late String _selectedType;
  late String _selectedFrequency;
  late List<TimeOfDay> _times;
  late bool _isCritical;

  String? _typeError;
  String? _frequencyError;
  String? _timesError;
  bool _showHelp = false;

  static const _frequencies = [
    'Once daily',
    'Twice daily',
    'Three times daily',
    'Every 8 hours',
    'As needed',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AndroidReliabilityService.instance.getStatus();

    final medicine = widget.existingMedicine;

    _nameController = TextEditingController(text: medicine?.name ?? '');
    _dosageController = TextEditingController(text: medicine?.dosage ?? '');
    _stockController = TextEditingController(
      text: medicine?.stock?.toString() ?? '',
    );

    _selectedType = medicine?.type ?? '';
    _selectedFrequency = medicine?.frequency ?? '';
    _times = medicine != null ? List<TimeOfDay>.from(medicine.times) : [];
    _isCritical = medicine?.isCritical ?? true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AndroidReliabilityService.instance.getStatus();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameController.dispose();
    _dosageController.dispose();
    _stockController.dispose();

    _nameFocusNode.dispose();
    _dosageFocusNode.dispose();
    _stockFocusNode.dispose();

    _scrollController.dispose();

    super.dispose();
  }

  List<TimeOfDay> _defaultTimes(String frequency) => switch (frequency) {
        'Once daily' => const [
            TimeOfDay(hour: 8, minute: 0),
          ],
        'Twice daily' => const [
            TimeOfDay(hour: 8, minute: 0),
            TimeOfDay(hour: 20, minute: 0),
          ],
        'Three times daily' => const [
            TimeOfDay(hour: 8, minute: 0),
            TimeOfDay(hour: 14, minute: 0),
            TimeOfDay(hour: 20, minute: 0),
          ],
        'Every 8 hours' => const [
            TimeOfDay(hour: 8, minute: 0),
            TimeOfDay(hour: 16, minute: 0),
            TimeOfDay(hour: 0, minute: 0),
          ],
        _ => [],
      };

  Future<void> _selectTime(int index) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _times[index],
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: AppColors.white,
            surface: AppColors.surface,
            onSurface: AppColors.ink,
          ),
        ),
        child: child!,
      ),
    );

    if (!mounted || selected == null) return;

    setState(() {
      _times = List<TimeOfDay>.of(_times)..[index] = selected;
      _timesError = null;
    });
  }

  Future<void> _scrollTo(GlobalKey key, {FocusNode? focusNode}) async {
    final targetContext = key.currentContext;
    if (targetContext == null) return;

    await Scrollable.ensureVisible(
      targetContext,
      duration: AppAnimations.emphasis,
      curve: Curves.easeInOut,
      alignment: 0.2,
    );

    if (mounted) focusNode?.requestFocus();
  }

  Future<void> _validateAndSave() async {
    FocusScope.of(context).unfocus();

    final formIsValid = _formKey.currentState?.validate() ?? false;

    setState(() {
      _typeError =
          _selectedType.isEmpty ? 'Please select a medicine type' : null;

      _frequencyError = _selectedFrequency.isEmpty
          ? 'Please choose how often you take this medicine'
          : null;

      _timesError = _selectedFrequency.isNotEmpty &&
              _selectedFrequency != 'As needed' &&
              _times.isEmpty
          ? 'Please add at least one reminder time'
          : null;
    });

    if (_nameController.text.trim().isEmpty) {
      return _scrollTo(_nameKey, focusNode: _nameFocusNode);
    }

    if (_dosageController.text.trim().isEmpty) {
      return _scrollTo(_dosageKey, focusNode: _dosageFocusNode);
    }

    if (_typeError != null) return _scrollTo(_typeKey);
    if (_frequencyError != null) return _scrollTo(_frequencyKey);
    if (_timesError != null) return _scrollTo(_timesKey);

    if (!formIsValid) {
      return _scrollTo(_stockKey, focusNode: _stockFocusNode);
    }

    if (_times.isNotEmpty) {
      final allowed = await PermissionGate.ensureMedicineReminderAccess(
        context,
        requireExactAlarmPrompt: _isCritical,
        reason:
            'Enable notifications so HydroDose can alert you on time for ${_nameController.text.trim()}.',
      );

      if (!allowed) {
        if (mounted) {
          AppToast.error(
            context,
            'Notification permission is required to activate medicine reminders.',
          );
        }
        return;
      }
    }

    final stockText = _stockController.text.trim();
    final old = widget.existingMedicine;

    final sameSchedule = old != null &&
        old.times.length == _times.length &&
        List.generate(
          _times.length,
          (i) =>
              old.times[i].hour == _times[i].hour &&
              old.times[i].minute == _times[i].minute,
        ).every((same) => same);

    final result = MedicineEntry(
      id: old?.id,
      blockId: old?.blockId,
      name: _nameController.text.trim(),
      dosage: _dosageController.text.trim(),
      type: _selectedType,
      frequency: _selectedFrequency,
      times: _times,
      stock: stockText.isEmpty ? null : int.tryParse(stockText),
      isCritical: _isCritical,
      takenSlots: sameSchedule ? old.takenSlots : {},
      skippedSlots: sameSchedule ? old.skippedSlots : {},
    );

    if (mounted) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingMedicine != null;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.ink,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: AppText.title.ink(
          isEditing ? 'Edit medicine' : 'Add medicine',
          size: 20,
        ),
      ),
      body: SafeArea(
        child: AppPadding.screen(
          child: Form(
            key: _formKey,
            child: ListView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(top: 8, bottom: 30),
              children: [
                _IntroCard(isEditing: isEditing),
                ValueListenableBuilder<AndroidReliabilityStatus>(
                  valueListenable:
                      AndroidReliabilityService.instance.statusNotifier,
                  builder: (_, status, __) {
                    if (!status.hasIssuesFor(PermissionScope.medicine)) {
                      return const SizedBox.shrink();
                    }
                    return const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: PermissionDangerZone(
                        scope: PermissionScope.medicine,
                      ),
                    );
                  },
                ),
                const AppGap.md(),
                _buildHelpCard(),
                const AppGap.xxl(),
                const AppSectionHeader.form(
                  'Medicine details',
                  subtitle: 'Enter the basic information',
                ),
                const AppGap.vertical(14),
                Container(
                  key: _nameKey,
                  child: AppTextField(
                    label: 'Medicine name',
                    hint: 'e.g. Vitamin D3',
                    prefixIcon: Icons.medication_outlined,
                    controller: _nameController,
                    focusNode: _nameFocusNode,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    onFieldSubmitted: (_) => _dosageFocusNode.requestFocus(),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Please enter the medicine name'
                        : null,
                  ),
                ),
                const AppGap.vertical(18),
                Container(
                  key: _dosageKey,
                  child: AppTextField(
                    label: 'Amount per dose',
                    helper: 'How much do you take each time?',
                    hint: 'e.g. 1 tablet',
                    prefixIcon: Icons.scale_outlined,
                    controller: _dosageController,
                    focusNode: _dosageFocusNode,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Please enter the amount per dose'
                        : null,
                  ),
                ),
                const AppGap.vertical(26),
                _buildTypeSelector(),
                const AppGap.vertical(26),
                _buildFrequencySelector(),
                const AppGap.xl(),
                _buildReminderTimes(),
                const AppGap.xxl(),
                Container(
                  key: _stockKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppSectionHeader.form(
                        'Medicine stock',
                        subtitle: 'Optional',
                      ),
                      const AppGap.vertical(5),
                      AppText.helper.muted(
                        'Track how many units you currently have.',
                        height: 1.4,
                      ),
                      const AppGap.md(),
                      AppTextField.number(
                        controller: _stockController,
                        focusNode: _stockFocusNode,
                        hint: 'e.g. 30',
                        prefixIcon: Icons.inventory_2_outlined,
                        textInputAction: TextInputAction.done,
                        labelSpacing: 12,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return null;

                          final number = int.tryParse(v.trim());

                          return number == null || number < 0
                              ? 'Enter a valid whole number'
                              : null;
                        },
                      ),
                    ],
                  ),
                ),
                const AppGap.vertical(20),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  radius: 18,
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _isCritical,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setState(() => _isCritical = v),
                    title: AppText.cardTitle('Important alarm'),
                    subtitle: AppText.caption(
                      _isCritical
                          ? 'On — rings like an alarm.'
                          : 'Off — pop-up notification only.',
                    ),
                  ),
                ),
                const AppGap.vertical(28),
                AppButton.primary(
                  isEditing ? 'Save changes' : 'Add medicine',
                  height: 56,
                  radius: 17,
                  fontSize: 15,
                  onPressed: _validateAndSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeSelector() => Container(
        key: _typeKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppSectionHeader.form(
              'Medicine type',
              subtitle: 'Choose the closest match',
            ),
            const AppGap.vertical(14),
            SizedBox(
              height: 105,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: MedicineTypeSpec.all.length,
                separatorBuilder: (_, __) => const AppGap.horizontal(10),
                itemBuilder: (_, index) {
                  final type = MedicineTypeSpec.all[index];
                  final selected = _selectedType == type.name;

                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedType = type.name;
                      _typeError = null;
                    }),
                    child: AnimatedContainer(
                      duration: AppAnimations.quick,
                      width: 88,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.blush : AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected ? AppColors.primary : AppColors.line,
                          width: selected ? 1.6 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(type.icon, color: type.color, size: 27),
                          const AppGap.vertical(9),
                          AppText.label.ink(
                            type.name,
                            weight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_typeError != null) ...[
              const AppGap.sm(),
              AppText.bodySmall.danger.semiBold(_typeError!),
            ],
          ],
        ),
      );

  Widget _buildFrequencySelector() => Container(
        key: _frequencyKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppSectionHeader.form(
              'Reminder schedule',
              subtitle: 'Choose the frequency prescribed for you',
            ),
            const AppGap.vertical(13),
            Wrap(
              spacing: 8,
              runSpacing: 9,
              children: _frequencies.map((frequency) {
                return AppChip(
                  label: frequency,
                  selected: _selectedFrequency == frequency,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 8,
                  ),
                  onSelected: (_) => setState(() {
                    _selectedFrequency = frequency;
                    _times = _defaultTimes(frequency);
                    _frequencyError = null;
                    _timesError = null;
                  }),
                );
              }).toList(),
            ),
            if (_frequencyError != null) ...[
              const AppGap.sm(),
              AppText.bodySmall.danger.semiBold(_frequencyError!),
            ],
          ],
        ),
      );

  Widget _buildReminderTimes() => Container(
        key: _timesKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_times.isNotEmpty) ...[
              AppText.body.ink.w700('Reminder times', size: 13),
              const AppGap.vertical(5),
              AppText.helper.muted(
                'Suggested times. Adjust them according to your prescription.',
                height: 1.4,
              ),
              const AppGap.vertical(10),
              for (var i = 0; i < _times.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard.soft(
                    radius: 16,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    onTap: () => _selectTime(i),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          color: AppColors.primary,
                        ),
                        const AppGap.horizontal(12),
                        Expanded(
                          child: AppText.body.ink.w700('Reminder ${i + 1}'),
                        ),
                        AppText.subtitle.primary.bold(
                          _times[i].format(context),
                          size: 15,
                        ),
                        const AppGap.horizontal(8),
                        const Icon(
                          Icons.edit_rounded,
                          color: AppColors.muted,
                          size: 17,
                        ),
                      ],
                    ),
                  ),
                ),
            ] else if (_selectedFrequency == 'As needed')
              _infoCard(
                'As-needed medicines do not have fixed reminder times.',
              )
            else if (_selectedFrequency.isNotEmpty)
              _infoCard(
                'Select a reminder frequency to create reminder times.',
              ),
            if (_timesError != null) ...[
              const AppGap.xs(),
              AppText.bodySmall.danger.semiBold(_timesError!),
            ],
          ],
        ),
      );

  Widget _infoCard(String message) => AppCard.tinted(
        child: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: AppColors.primary,
            ),
            const AppGap.horizontal(10),
            Expanded(
              child: AppText.bodySmall.ink(message, height: 1.4),
            ),
          ],
        ),
      );

  Widget _buildHelpCard() => AppCard.soft(
        padding: EdgeInsets.zero,
        radius: 16,
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _showHelp = !_showHelp),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.help_outline_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const AppGap.horizontal(10),
                    Expanded(
                      child: AppText.bodySmall.ink.w700(
                        'Need help adding a medicine?',
                      ),
                    ),
                    Icon(
                      _showHelp
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
            if (_showHelp) ...[
              const AppDivider(),
              const Padding(
                padding: EdgeInsets.all(15),
                child: Column(
                  children: [
                    _HelpStep(1, 'Enter the medicine name from its packaging.'),
                    _HelpStep(2, 'Enter how much you take each time.'),
                    _HelpStep(3, 'Choose its type and prescribed frequency.'),
                    _HelpStep(4, 'Review and adjust the reminder times.'),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.isEditing});

  final bool isEditing;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(19),
        radius: 22,
        gradient: AppGradients.medicineHero,
        shadow: null,
        child: Row(
          children: [
            AppIcon.box(
              Icons.medication_rounded,
              boxSize: 48,
              size: 26,
              color: AppColors.white,
              background: AppColors.white.withValues(alpha: .16),
              radius: 15,
            ),
            const AppGap.horizontal(14),
            Expanded(
              child: AppText.body.white.semiBold(
                isEditing
                    ? 'Update your medicine details and schedule.'
                    : 'Add your medicine and create a simple reminder schedule.',
                size: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
}

class _HelpStep extends StatelessWidget {
  const _HelpStep(this.number, this.text);

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppNumberBadge(number),
            const AppGap.horizontal(10),
            Expanded(
              child: AppText.bodySmall.ink(text, height: 1.4),
            ),
          ],
        ),
      );
}
