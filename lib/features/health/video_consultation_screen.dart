import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/swasthya_text_field.dart';
import '../doctor/doctor_model.dart';

class VideoConsultationScreen extends StatefulWidget {
  const VideoConsultationScreen({super.key});

  @override
  State<VideoConsultationScreen> createState() =>
      _VideoConsultationScreenState();
}

class _VideoConsultationScreenState
    extends State<VideoConsultationScreen> {
  String _searchQuery = '';
  List<DoctorModel> _doctors = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  Future<void> _fetchDoctors() async {
    final list = await SupabaseService.instance.fetchDoctors();
    if (!mounted) return;
    setState(() {
      _doctors = list;
      _loading = false;
    });
  }

  List<DoctorModel> get _filteredDoctors {
    if (_searchQuery.isEmpty) return _doctors;
    final q = _searchQuery.toLowerCase();
    return _doctors
        .where((d) =>
            d.name.toLowerCase().contains(q) ||
            d.specialty.toLowerCase().contains(q))
        .toList();
  }

  // ── Book appointment bottom sheet ──────────────────────────────────────────
  void _showBookingSheet(DoctorModel doctor) {
    DateTime selectedDate =
        DateTime.now().add(const Duration(days: 1));
    String selectedTime = '10:00';
    final notesCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Book Appointment',
                    style: AppTypography.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '${doctor.name} · ${doctor.specialty}',
                  style: AppTypography.bodySmall,
                ),
                const SizedBox(height: 20),

                // Date picker
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now()
                          .add(const Duration(days: 30)),
                    );
                    if (picked != null) {
                      setSheet(() => selectedDate = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            color: AppColors.primary, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                          style: AppTypography.bodyMedium,
                        ),
                        const Spacer(),
                        const Icon(Icons.chevron_right_rounded,
                            color: AppColors.secondary, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Time slots
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    '09:00','10:00','11:00','14:00','15:00','16:00',
                  ].map((t) {
                    final selected = t == selectedTime;
                    return GestureDetector(
                      onTap: () =>
                          setSheet(() => selectedTime = t),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          t,
                          style: AppTypography.labelMedium.copyWith(
                            color: selected
                                ? AppColors.white
                                : AppColors.onSurface,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                SwasthyaTextField(
                  controller: notesCtrl,
                  hint: 'Describe your symptoms (optional)',
                  maxLines: 2,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 20),

                // Confirm button
                GradientButton(
                  label: 'Confirm Booking',
                  icon: Icons.check_circle_rounded,
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await _confirmBooking(
                      doctor: doctor,
                      date: selectedDate,
                      time: selectedTime,
                      notes: notesCtrl.text.trim().isEmpty
                          ? null
                          : notesCtrl.text.trim(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmBooking({
    required DoctorModel doctor,
    required DateTime date,
    required String time,
    String? notes,
  }) async {
    final channel = 'swasthyasetu_${doctor.id}';
    final doctorId =
        doctor.supabaseId ?? '00000000-0000-0000-0000-000000000021';

    final appt = await SupabaseService.instance.bookAppointment(
      doctorSupabaseId: doctorId,
      date: date,
      time: time,
      agoraChannel: channel,
      notes: notes,
    );

    if (!mounted) return;

    if (appt != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✓ Appointment booked with ${doctor.name} on '
            '${date.day}/${date.month} at $time',
          ),
          backgroundColor: AppColors.tertiary,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not book appointment. Try again.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(
        title: 'Consult a Doctor',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Hero card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                const Icon(Icons.video_call_rounded,
                    color: AppColors.white, size: 44),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Video Consultation',
                          style: AppTypography.titleSmall
                              .copyWith(color: AppColors.white)),
                      const SizedBox(height: 4),
                      Text('Connect with a doctor in minutes',
                          style: AppTypography.bodySmall.copyWith(
                              color:
                                  AppColors.white.withAlpha(200))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Search
          SwasthyaTextField(
            hint: 'Search by name or specialty…',
            prefixIcon: const Icon(Icons.search_rounded,
                color: AppColors.secondary, size: 20),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
          const SizedBox(height: 24),

          SectionHeader(title: 'Available Doctors'),

          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: CircularProgressIndicator(
                    color: AppColors.primary),
              ),
            )
          else if (_filteredDoctors.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Text('No doctors match your search',
                    style: AppTypography.bodySmall),
              ),
            )
          else
            ..._filteredDoctors.map(
              (d) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _DoctorCard(
                  doctor: d,
                  onTap: () =>
                      context.push(AppRoutes.videoCall, extra: d),
                  onBook: () => _showBookingSheet(d),
                ),
              ),
            ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ── Doctor card ────────────────────────────────────────────────────────────────

class _DoctorCard extends StatelessWidget {
  const _DoctorCard({
    required this.doctor,
    required this.onTap,
    required this.onBook,
  });
  final DoctorModel doctor;
  final VoidCallback onTap;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primaryContainer,
                child: Text(
                  doctor.initial,
                  style: AppTypography.titleMedium
                      .copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 16),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doctor.name, style: AppTypography.titleSmall),
                    const SizedBox(height: 2),
                    Text(doctor.specialty,
                        style: AppTypography.bodySmall),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 14, color: Color(0xFFF59E0B)),
                        const SizedBox(width: 4),
                        Text(
                          '${doctor.rating} (${doctor.reviewCount})',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('· ${doctor.experience}',
                            style: AppTypography.labelSmall),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ChipTag(
                label: doctor.isAvailable ? 'Available' : 'Busy',
                variant: doctor.isAvailable
                    ? ChipTagVariant.tertiary
                    : ChipTagVariant.surface,
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: doctor.isAvailable ? onTap : null,
                  icon: const Icon(Icons.video_call_rounded, size: 18),
                  label: const Text('Join Call'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side:
                        const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onBook,
                  icon: const Icon(Icons.calendar_today_rounded,
                      size: 18),
                  label: const Text('Book Appointment'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
