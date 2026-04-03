import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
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

class _VideoConsultationScreenState extends State<VideoConsultationScreen> {
  String _searchQuery = '';

  List<DoctorModel> get _filteredDoctors {
    if (_searchQuery.isEmpty) return DoctorModel.dummyList;
    final q = _searchQuery.toLowerCase();
    return DoctorModel.dummyList
        .where((d) =>
            d.name.toLowerCase().contains(q) ||
            d.specialty.toLowerCase().contains(q))
        .toList();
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
                              color: AppColors.white.withAlpha(200))),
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

          if (_filteredDoctors.isEmpty)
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
                ),
              ),
            ),

          const SizedBox(height: 8),
          GradientButton(
            label: 'Book Appointment',
            icon: Icons.calendar_today_rounded,
            onPressed: () {},
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  const _DoctorCard({required this.doctor, required this.onTap});
  final DoctorModel doctor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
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
          // Right: availability status
          ChipTag(
            label: doctor.isAvailable ? 'Available' : 'Busy',
            variant: doctor.isAvailable
                ? ChipTagVariant.tertiary
                : ChipTagVariant.surface,
          ),
        ],
      ),
    );
  }
}
