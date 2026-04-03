/// Doctor data model used across consultation and call screens.
class DoctorModel {
  const DoctorModel({
    required this.id,
    required this.name,
    required this.specialty,
    required this.rating,
    required this.reviewCount,
    required this.experience,
    required this.isAvailable,
    this.fee = 299,
    this.languages = const ['English', 'Hindi'],
  });

  final String id;
  final String name;
  final String specialty;
  final String rating;
  final int reviewCount;
  final String experience;
  final bool isAvailable;
  final int fee;
  final List<String> languages;

  /// Initial letter for avatar display.
  String get initial => name.isNotEmpty ? name[4] : '?';

  /// Dummy doctor list — replace with API data later.
  static const List<DoctorModel> dummyList = [
    DoctorModel(
      id: 'doc_001',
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
