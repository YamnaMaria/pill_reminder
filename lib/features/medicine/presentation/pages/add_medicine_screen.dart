import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_gradients.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';

import 'package:pill_reminder/features/medicine/domain/models/medicine_entry.dart';

import 'package:pill_reminder/core/widgets/app_text.dart';

class AddMedicineScreen extends StatefulWidget {
  final MedicineEntry? existingMedicine;

  const AddMedicineScreen({
    super.key,
    this.existingMedicine,
  });

  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _stockController;

  late String _selectedType;
  late String _selectedFrequency;
  late List<TimeOfDay> _times;

  final List<_MedicineType> _types = const [
    _MedicineType('Tablet', Icons.medication_rounded, AppColors.medicineAccent),
    _MedicineType('Capsule', Icons.vaccines_rounded, AppColors.blue),
    _MedicineType('Syrup', Icons.local_drink_rounded, AppColors.teal),
    _MedicineType('Drops', Icons.water_drop_rounded, AppColors.cyan),
    _MedicineType('Injection', Icons.colorize_rounded, AppColors.rose),
    _MedicineType(
        'Other', Icons.medical_services_rounded, AppColors.lavenderMuted),
  ];

  final List<String> _frequencies = const [
    'Once daily',
    'Twice daily',
    'Three times daily',
    'Every 8 hours',
    'As needed',
  ];

  @override
  void initState() {
    super.initState();

    final medicine = widget.existingMedicine;

    _nameController = TextEditingController(text: medicine?.name ?? '');
    _dosageController = TextEditingController(text: medicine?.dosage ?? '');
    _stockController = TextEditingController(
      text: medicine?.stock?.toString() ?? '',
    );

    _selectedType = medicine?.type ?? 'Tablet';
    _selectedFrequency = medicine?.frequency ?? 'Once daily';
    _times = medicine != null
        ? List<TimeOfDay>.from(medicine.times)
        : _defaultTimes(_selectedFrequency);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  List<TimeOfDay> _defaultTimes(String frequency) {
    switch (frequency) {
      case 'Once daily':
        return const [TimeOfDay(hour: 8, minute: 0)];

      case 'Twice daily':
        return const [
          TimeOfDay(hour: 8, minute: 0),
          TimeOfDay(hour: 20, minute: 0),
        ];

      case 'Three times daily':
        return const [
          TimeOfDay(hour: 8, minute: 0),
          TimeOfDay(hour: 14, minute: 0),
          TimeOfDay(hour: 20, minute: 0),
        ];

      case 'Every 8 hours':
        return const [
          TimeOfDay(hour: 8, minute: 0),
          TimeOfDay(hour: 16, minute: 0),
          TimeOfDay(hour: 0, minute: 0),
        ];

      case 'As needed':
        return [];

      default:
        return [];
    }
  }

  void _changeFrequency(String frequency) {
    setState(() {
      _selectedFrequency = frequency;
      _times = _defaultTimes(frequency);
    });
  }

  Future<void> _selectTime(int index) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _times[index],
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.white,
              surface: AppColors.surface,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected != null) {
      setState(() {
        final updatedTimes = List<TimeOfDay>.of(_times);
        updatedTimes[index] = selected;
        _times = updatedTimes;
      });
    }
  }

  void _saveMedicine() {
    if (!_formKey.currentState!.validate()) return;

    final stockText = _stockController.text.trim();
    final parsedStock = stockText.isEmpty ? null : int.tryParse(stockText);

    final oldMedicine = widget.existingMedicine;

    // Keep taken statuses only when the reminder times are unchanged.
    final sameSchedule = oldMedicine != null &&
        oldMedicine.times.length == _times.length &&
        List.generate(
          _times.length,
          (i) =>
              oldMedicine.times[i].hour == _times[i].hour &&
              oldMedicine.times[i].minute == _times[i].minute,
        ).every((same) => same);

    final result = MedicineEntry(
      id: oldMedicine?.id,
      name: _nameController.text.trim(),
      dosage: _dosageController.text.trim(),
      type: _selectedType,
      frequency: _selectedFrequency,
      times: _times,
      stock: parsedStock,
      takenSlots: sameSchedule ? oldMedicine.takenSlots : {},
    );

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingMedicine != null;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.canvas,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: AppText(
          isEditing ? 'Edit medicine' : 'Add medicine',
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
            children: [
              _introCard(isEditing),
              const SizedBox(height: 24),
              _sectionTitle('Medicine details', 'Enter the basic information'),
              const SizedBox(height: 14),
              _fieldLabel('Medicine name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  hint: 'e.g. Vitamin D3',
                  icon: Icons.medication_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter the medicine name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              _fieldLabel('Dosage'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _dosageController,
                decoration: _inputDecoration(
                  hint: 'e.g. 500 mg, 1 tablet',
                  icon: Icons.scale_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter the dosage';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              _sectionTitle('Medicine type', 'Choose the closest match'),
              const SizedBox(height: 14),
              SizedBox(
                height: 105,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _types.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final type = _types[index];
                    final selected = _selectedType == type.name;

                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedType = type.name);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 88,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: selected ? AppColors.blush : AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color:
                                selected ? AppColors.primary : AppColors.line,
                            width: selected ? 1.6 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(type.icon, color: type.color, size: 27),
                            const SizedBox(height: 9),
                            AppText(
                              type.name,
                              style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 26),
              _sectionTitle('Reminder schedule', 'How often do you take it?'),
              const SizedBox(height: 13),
              Wrap(
                spacing: 8,
                runSpacing: 9,
                children: _frequencies.map((frequency) {
                  final selected = _selectedFrequency == frequency;

                  return ChoiceChip(
                    label: AppText(frequency),
                    selected: selected,
                    onSelected: (_) => _changeFrequency(frequency),
                    selectedColor: AppColors.blush,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: selected ? AppColors.primary : AppColors.line,
                    ),
                    labelStyle: TextStyle(
                      color: AppColors.ink,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 8,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              if (_times.isNotEmpty) ...[
                _fieldLabel('Reminder times'),
                const SizedBox(height: 10),
                ...List.generate(_times.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _selectTime(index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppText(
                                'Reminder ${index + 1} · Tap to edit',
                                style: TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            AppText(
                              _times[index].format(context),
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.edit_rounded,
                              color: AppColors.muted,
                              size: 17,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ] else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.blush,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: AppColors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppText(
                          'As-needed medicines do not have fixed reminder times.',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              _sectionTitle('Medicine stock', 'Optional'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _stockController,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(
                  hint: 'e.g. 30 tablets',
                  icon: Icons.inventory_2_outlined,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final number = int.tryParse(value.trim());
                  if (number == null || number < 0) {
                    return 'Enter a valid stock quantity';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _saveMedicine,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  child: AppText(
                    isEditing ? 'Save changes' : 'Add medicine',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _introCard(bool isEditing) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: AppGradients.medicineHero,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.medication_rounded,
              color: AppColors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: AppText(
              isEditing
                  ? 'Update your medicine details and schedule.'
                  : 'Add your medicine and create a simple reminder schedule.',
              style: const TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.w600,
                height: 1.4,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          title,
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        AppText(
          subtitle,
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return AppText(
      label,
      style: TextStyle(
        color: AppColors.ink,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.muted, fontSize: 13),
      prefixIcon: Icon(icon, color: AppColors.muted, size: 20),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    );
  }
}

class _MedicineType {
  final String name;
  final IconData icon;
  final Color color;

  const _MedicineType(this.name, this.icon, this.color);
}
