import 'package:pill_reminder/core/utils/date_keys.dart';

/// Pure medicine-domain rules shared by every medicine-facing screen.
class MedicineService {
  const MedicineService();

  MedicineDoseMutation? markDoseTaken({
    required Map<String, dynamic> medicine,
    required int slotIndex,
    required DateTime timestamp,
  }) {
    final times = medicine['times'] as List? ?? const [];
    if (slotIndex < 0 || slotIndex >= times.length) return null;

    final takenSlots = (medicine['takenSlots'] as List? ?? const [])
        .whereType<num>()
        .map((value) => value.toInt())
        .toSet();
    if (!takenSlots.add(slotIndex)) return null;

    final skippedSlots = (medicine['skippedSlots'] as List? ?? const [])
        .whereType<num>()
        .map((value) => value.toInt())
        .toSet()
      ..remove(slotIndex);

    final sortedSlots = takenSlots.toList()..sort();
    final updated = Map<String, dynamic>.from(medicine)
      ..['takenSlots'] = sortedSlots
      ..['skippedSlots'] = (skippedSlots.toList()..sort());

    final currentStock = (updated['stock'] as num?)?.toInt();
    if (currentStock != null && currentStock > 0) {
      updated['stock'] = currentStock - 1;
    }

    final medicineId = medicine['id']?.toString() ?? '';
    final event = <String, dynamic>{
      'id': '${medicineId}_${slotIndex}_${timestamp.microsecondsSinceEpoch}',
      'medicineId': medicineId,
      'medicineName': medicine['name']?.toString() ?? 'Medicine',
      'slotIndex': slotIndex,
      'time': timestamp.toIso8601String(),
      'day': dateKey(timestamp),
      'status': 'taken',
    };
    return MedicineDoseMutation(updatedMedicine: updated, event: event);
  }

  MedicineDoseMutation? markDoseSkipped({
    required Map<String, dynamic> medicine,
    required int slotIndex,
    required DateTime timestamp,
  }) {
    final times = medicine['times'] as List? ?? const [];
    if (slotIndex < 0 || slotIndex >= times.length) return null;

    final skippedSlots = (medicine['skippedSlots'] as List? ?? const [])
        .whereType<num>()
        .map((value) => value.toInt())
        .toSet();
    if (!skippedSlots.add(slotIndex)) return null;

    final sortedSkipped = skippedSlots.toList()..sort();
    final updated = Map<String, dynamic>.from(medicine)
      ..['skippedSlots'] = sortedSkipped;

    final medicineId = medicine['id']?.toString() ?? '';
    final event = <String, dynamic>{
      'id':
          '${medicineId}_skip_${slotIndex}_${timestamp.microsecondsSinceEpoch}',
      'medicineId': medicineId,
      'medicineName': medicine['name']?.toString() ?? 'Medicine',
      'slotIndex': slotIndex,
      'time': timestamp.toIso8601String(),
      'day': dateKey(timestamp),
      'status': 'skipped',
    };
    return MedicineDoseMutation(updatedMedicine: updated, event: event);
  }

  Map<String, dynamic>? undoDose({
    required Map<String, dynamic> medicine,
    required int slotIndex,
  }) {
    final takenSlots = (medicine['takenSlots'] as List? ?? const [])
        .whereType<num>()
        .map((value) => value.toInt())
        .toSet();
    if (!takenSlots.remove(slotIndex)) return null;
    final sortedSlots = takenSlots.toList()..sort();
    final updated = Map<String, dynamic>.from(medicine)
      ..['takenSlots'] = sortedSlots;
    final currentStock = (updated['stock'] as num?)?.toInt();
    if (currentStock != null) {
      updated['stock'] = currentStock + 1;
    }
    return updated;
  }

  int scheduledDoseCount(Iterable<Map<String, dynamic>> medicines) =>
      medicines.fold<int>(
        0,
        (total, medicine) =>
            total + ((medicine['times'] as List?)?.length ?? 0),
      );
}

class MedicineDoseMutation {
  const MedicineDoseMutation({
    required this.updatedMedicine,
    required this.event,
  });
  final Map<String, dynamic> updatedMedicine;
  final Map<String, dynamic> event;
}
