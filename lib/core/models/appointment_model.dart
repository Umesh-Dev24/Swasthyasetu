/// Appointment model — mirrors the `appointments` Supabase table.
class AppointmentModel {
  const AppointmentModel({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialty,
    required this.appointmentDate,
    required this.appointmentTime,
    required this.status,
    required this.type,
    this.notes,
    this.agoraChannel,
    this.createdAt,
  });

  final String id;
  final String patientId;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialty;
  final DateTime appointmentDate;
  final String appointmentTime;
  final String status; // pending | confirmed | completed | cancelled | rejected
  final String type;  // video | in_person
  final String? notes;
  final String? agoraChannel;
  final DateTime? createdAt;

  bool get isUpcoming =>
      status == 'pending' || status == 'confirmed';

  bool get isPast =>
      status == 'completed' || status == 'cancelled' || status == 'rejected';

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    final doctorMap =
        (json['doctors'] as Map<String, dynamic>?) ?? {};
    final usersMap =
        (doctorMap['users'] as Map<String, dynamic>?) ?? {};

    return AppointmentModel(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      doctorId: json['doctor_id'] as String,
      doctorName:
          usersMap['name'] as String? ?? 'Unknown Doctor',
      doctorSpecialty:
          doctorMap['specialization'] as String? ?? '',
      appointmentDate: DateTime.parse(
          json['appointment_date'] as String),
      appointmentTime:
          json['appointment_time'] as String? ?? '10:00',
      status: json['status'] as String? ?? 'pending',
      type: json['type'] as String? ?? 'video',
      notes: json['notes'] as String?,
      agoraChannel: json['agora_channel'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}
