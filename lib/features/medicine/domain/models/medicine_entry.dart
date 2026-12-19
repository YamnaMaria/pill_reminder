import 'package:flutter/material.dart';

/// Immutable medicine schedule value used by the medicine feature.
class MedicineEntry {
  final String id;
  final String name;
  final String dosage;
  final String type;
  final String frequency;
  final List<TimeOfDay> times;
  final int? stock;
  final Set<int> takenSlots;

  MedicineEntry({
    String? id,
    required this.name,
    required this.dosage,
    required this.type,
    required this.frequency,
    required List<TimeOfDay> times,
    this.stock,
    Set<int>? takenSlots,
  })  : id = id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        times = List<TimeOfDay>.unmodifiable(times),
        takenSlots = Set<int>.unmodifiable(takenSlots ?? const {});

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'type': type,
        'frequency': frequency,
        'times': times.map((time) => '${time.hour}:${time.minute}').toList(),
        'stock': stock,
        'takenSlots': takenSlots.toList()..sort(),
      };

  factory MedicineEntry.fromMap(Map<String, dynamic> map) {
    final parsedTimes = (map['times'] as List? ?? const []).map((value) {
      final parts = value.toString().split(':');
      final hour = int.tryParse(parts.first) ?? 0;
      final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
      return TimeOfDay(hour: hour.clamp(0, 23), minute: minute.clamp(0, 59));
    }).toList(growable: false);
    return MedicineEntry(
      id: map['id']?.toString(),
      name: map['name']?.toString() ?? '',
      dosage: map['dosage']?.toString() ?? '',
      type: map['type']?.toString() ?? 'Tablet',
      frequency: map['frequency']?.toString() ?? 'Once daily',
      times: parsedTimes,
      stock: (map['stock'] as num?)?.toInt(),
      takenSlots: (map['takenSlots'] as List? ?? const [])
          .whereType<num>()
          .map((value) => value.toInt())
          .toSet(),
    );
  }
}
