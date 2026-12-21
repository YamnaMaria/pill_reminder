import 'package:flutter/material.dart';
import 'package:pill_reminder/core/theme/app_colors.dart';

/// Single source of truth for medicine type metadata (icon + accent color).
class MedicineTypeSpec {
  const MedicineTypeSpec(this.name, this.icon, this.color);

  final String name;
  final IconData icon;
  final Color color;

  static const List<MedicineTypeSpec> all = [
    MedicineTypeSpec(
      'Tablet',
      Icons.medication_rounded,
      AppColors.medicineAccent,
    ),
    MedicineTypeSpec('Capsule', Icons.vaccines_rounded, AppColors.blue),
    MedicineTypeSpec('Syrup', Icons.local_drink_rounded, AppColors.teal),
    MedicineTypeSpec('Drops', Icons.water_drop_rounded, AppColors.cyan),
    MedicineTypeSpec('Injection', Icons.colorize_rounded, AppColors.rose),
    MedicineTypeSpec(
      'Other',
      Icons.medical_services_rounded,
      AppColors.lavenderMuted,
    ),
  ];

  static const MedicineTypeSpec fallback = MedicineTypeSpec(
    'Other',
    Icons.medical_services_rounded,
    AppColors.lavenderMuted,
  );

  static MedicineTypeSpec of(String type) =>
      all.firstWhere((spec) => spec.name == type, orElse: () => fallback);
}

/// Immutable medicine schedule value used by the medicine feature.
class MedicineEntry {
  MedicineEntry({
    String? id,
    this.blockId,
    required this.name,
    required this.dosage,
    required this.type,
    required this.frequency,
    required List<TimeOfDay> times,
    this.stock,
    this.isCritical = true,
    Set<int>? takenSlots,
    Set<int>? skippedSlots,
  })  : id = id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        times = List<TimeOfDay>.unmodifiable(times),
        takenSlots = Set<int>.unmodifiable(takenSlots ?? const {}),
        skippedSlots = Set<int>.unmodifiable(skippedSlots ?? const {});

  final String id;
  final int? blockId;
  final String name;
  final String dosage;
  final String type;
  final String frequency;
  final List<TimeOfDay> times;
  final int? stock;
  final bool isCritical;
  final Set<int> takenSlots;
  final Set<int> skippedSlots;

  MedicineTypeSpec get typeSpec => MedicineTypeSpec.of(type);

  Map<String, dynamic> toMap() => {
        'id': id,
        if (blockId != null) 'blockId': blockId,
        'name': name,
        'dosage': dosage,
        'type': type,
        'frequency': frequency,
        'times': times.map((time) => '${time.hour}:${time.minute}').toList(),
        'stock': stock,
        'isCritical': isCritical,
        'takenSlots': takenSlots.toList()..sort(),
        'skippedSlots': skippedSlots.toList()..sort(),
      };

  factory MedicineEntry.fromMap(Map<String, dynamic> map) {
    final parsedTimes = (map['times'] as List? ?? const []).map((value) {
      final parts = value.toString().split(':');
      final hour = int.tryParse(parts.first) ?? 0;
      final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
      return TimeOfDay(
        hour: hour.clamp(0, 23),
        minute: minute.clamp(0, 59),
      );
    }).toList(growable: false);

    return MedicineEntry(
      id: map['id']?.toString(),
      blockId: (map['blockId'] as num?)?.toInt(),
      name: map['name']?.toString() ?? '',
      dosage: map['dosage']?.toString() ?? '',
      type: map['type']?.toString() ?? 'Tablet',
      frequency: map['frequency']?.toString() ?? 'Once daily',
      times: parsedTimes,
      stock: (map['stock'] as num?)?.toInt(),
      isCritical: map['isCritical'] is bool ? map['isCritical'] as bool : true,
      takenSlots: (map['takenSlots'] as List? ?? const [])
          .whereType<num>()
          .map((value) => value.toInt())
          .toSet(),
      skippedSlots: (map['skippedSlots'] as List? ?? const [])
          .whereType<num>()
          .map((value) => value.toInt())
          .toSet(),
    );
  }

}
