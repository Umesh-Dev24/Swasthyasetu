/// Medicine model — mirrors the `medicines` Supabase table.
class MedicineModel {
  MedicineModel({
    required this.id,
    required this.patientId,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.timing,
    this.prescriptionId,
    this.instructions,
    this.startDate,
    this.endDate,
    this.takenToday = false,
    this.lastTaken,
  });

  final String id;
  final String patientId;
  final String? prescriptionId;
  final String name;
  final String dosage;
  final String frequency;
  final String timing;
  final String? instructions;
  final DateTime? startDate;
  final DateTime? endDate;
  bool takenToday;
  final DateTime? lastTaken;

  factory MedicineModel.fromJson(Map<String, dynamic> json) {
    return MedicineModel(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      prescriptionId: json['prescription_id'] as String?,
      name: json['name'] as String? ?? '',
      dosage: json['dosage'] as String? ?? '1 dose',
      frequency: json['frequency'] as String? ?? 'Once daily',
      timing: json['timing'] as String? ?? 'Morning',
      instructions: json['instructions'] as String?,
      startDate: json['start_date'] != null
          ? DateTime.tryParse(json['start_date'] as String)
          : null,
      endDate: json['end_date'] != null
          ? DateTime.tryParse(json['end_date'] as String)
          : null,
      takenToday: (json['taken_today'] as bool?) ?? false,
      lastTaken: json['last_taken'] != null
          ? DateTime.tryParse(json['last_taken'] as String)
          : null,
    );
  }

  Map<String, dynamic> toInsertMap() => {
        'patient_id': patientId,
        'prescription_id': prescriptionId,
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'timing': timing,
        'instructions': instructions,
        'start_date': startDate?.toIso8601String().split('T').first,
        'end_date': endDate?.toIso8601String().split('T').first,
        'taken_today': takenToday,
      };
}
