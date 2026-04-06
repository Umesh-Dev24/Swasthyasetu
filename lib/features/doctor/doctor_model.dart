/// Doctor data model used across consultation, call and chat screens.
class DoctorModel {
  const DoctorModel({
    required this.id,
    required this.name,
    required this.specialty,
    required this.rating,
    required this.reviewCount,
    required this.experience,
    required this.isAvailable,
    this.supabaseId,
    this.doctorUserId,
    this.fee = 299,
    this.languages = const ['English', 'Hindi'],
    this.bio,
  });

  /// Slug-style ID for Agora channel naming (e.g. 'doc_001').
  final String id;

  /// UUID from the `doctors` table — used as FK when booking appointments.
  final String? supabaseId;

  /// UUID from the `users` table for this doctor — used for chat messages.
  final String? doctorUserId;

  final String name;
  final String specialty;
  final String rating;
  final int reviewCount;
  final String experience;
  final bool isAvailable;
  final int fee;
  final List<String> languages;
  final String? bio;

  /// First letter of the doctor's first name (after "Dr. ").
  String get initial =>
      name.length > 4 ? name[4] : (name.isNotEmpty ? name[0] : '?');

  // ── Supabase factory ───────────────────────────────────────────────────────

  factory DoctorModel.fromJson(Map<String, dynamic> json) {
    final userMap =
        (json['users'] as Map<String, dynamic>?) ?? {};
    final rawLangs =
        json['languages'] as List<dynamic>? ?? [];
    return DoctorModel(
      id: (json['slug'] as String?) ?? json['id'] as String,
      supabaseId: json['id'] as String?,
      // user_id is the FK to users table — needed for chat messages
      doctorUserId: json['user_id'] as String?,
      name: userMap['name'] as String? ?? 'Unknown Doctor',
      specialty: json['specialization'] as String? ?? '',
      rating:
          (json['rating'] as num?)?.toStringAsFixed(1) ?? '4.5',
      reviewCount: (json['total_reviews'] as int?) ?? 0,
      experience:
          '${(json['years_experience'] as int?) ?? 5} yrs',
      isAvailable: (json['available'] as bool?) ?? false,
      fee: ((json['consultation_fee'] as num?)?.toInt()) ?? 299,
      languages: rawLangs.map((e) => e.toString()).toList(),
      bio: json['bio'] as String?,
    );
  }

  /// Fallback static list used if Supabase is unavailable.
  static const List<DoctorModel> dummyList = [
    DoctorModel(
      id: 'doc_001',
      supabaseId: '00000000-0000-0000-0000-000000000021',
      doctorUserId: '00000000-0000-0000-0000-000000000011',
      name: 'Dr. Priya Sharma',
      specialty: 'General Physician',
      rating: '4.9',
      reviewCount: 284,
      experience: '8 yrs',
      isAvailable: true,
      fee: 199,
      languages: ['English', 'Hindi', 'Telugu'],
    ),
    DoctorModel(
      id: 'doc_002',
      supabaseId: '00000000-0000-0000-0000-000000000022',
      doctorUserId: '00000000-0000-0000-0000-000000000012',
      name: 'Dr. Ravi Kumar',
      specialty: 'Cardiologist',
      rating: '4.8',
      reviewCount: 176,
      experience: '14 yrs',
      isAvailable: true,
      fee: 499,
      languages: ['English', 'Telugu'],
    ),
    DoctorModel(
      id: 'doc_003',
      supabaseId: '00000000-0000-0000-0000-000000000023',
      doctorUserId: '00000000-0000-0000-0000-000000000013',
      name: 'Dr. Meena Reddy',
      specialty: 'Paediatrician',
      rating: '4.7',
      reviewCount: 312,
      experience: '10 yrs',
      isAvailable: false,
      fee: 299,
      languages: ['English', 'Telugu', 'Hindi'],
    ),
    DoctorModel(
      id: 'doc_004',
      supabaseId: '00000000-0000-0000-0000-000000000024',
      doctorUserId: '00000000-0000-0000-0000-000000000014',
      name: 'Dr. Arjun Patel',
      specialty: 'Dermatologist',
      rating: '4.6',
      reviewCount: 98,
      experience: '6 yrs',
      isAvailable: true,
      fee: 349,
      languages: ['English', 'Hindi', 'Gujarati'],
    ),
    DoctorModel(
      id: 'doc_005',
      supabaseId: '00000000-0000-0000-0000-000000000025',
      doctorUserId: '00000000-0000-0000-0000-000000000015',
      name: 'Dr. Sunita Rao',
      specialty: 'Gynaecologist',
      rating: '4.9',
      reviewCount: 421,
      experience: '16 yrs',
      isAvailable: true,
      fee: 399,
      languages: ['English', 'Telugu', 'Kannada'],
    ),
  ];
}
