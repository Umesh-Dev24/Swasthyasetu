import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/appointment_model.dart';
import '../../core/models/medicine_model.dart';
import '../../core/router/app_router.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/bottom_nav_bar.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/section_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;

  // Live data
  List<MedicineModel> _medicines = [];
  List<AppointmentModel> _appointments = [];
  String _userName = 'there';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final results = await Future.wait([
      SupabaseService.instance.fetchMedicines(),
      SupabaseService.instance.fetchAppointments(),
      SupabaseService.instance.fetchUserProfile(),
    ]);

    if (!mounted) return;
    setState(() {
      _medicines = results[0] as List<MedicineModel>;
      _appointments = results[1] as List<AppointmentModel>;
      final profile = results[2] as Map<String, dynamic>?;
      if (profile != null && profile['name'] != null) {
        final parts = (profile['name'] as String).split(' ');
        _userName = parts.isNotEmpty ? parts.first : 'there';
      }
      _loading = false;
    });
  }

  void _onNavTap(int index) {
    setState(() => _navIndex = index);
    switch (index) {
      case 0:
        break;
      case 1:
        context.go(AppRoutes.aiChatbot);
      case 2:
        context.go(AppRoutes.healthRecords);
      case 3:
        context.go(AppRoutes.profile);
    }
  }

  List<MedicineModel> get _todayMedicines => _medicines.take(3).toList();

  AppointmentModel? get _nextAppointment =>
      _appointments.where((a) => a.isUpcoming).firstOrNull;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            // ── Hero header ─────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
                decoration: const BoxDecoration(
                  gradient: AppGradients.hero,
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(32)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, $_userName 👋',
                              style: AppTypography.titleLarge.copyWith(
                                color: AppColors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'How are you feeling today?',
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.white.withAlpha(200),
                              ),
                            ),
                          ],
                        ),
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.white.withAlpha(40),
                          child: const Icon(
                            Icons.person_rounded,
                            color: AppColors.white,
                            size: 26,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Search bar
                    GestureDetector(
                      onTap: () =>
                          context.push(AppRoutes.videoConsultation),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.white.withAlpha(30),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 12),
                            const Icon(Icons.search_rounded,
                                color: AppColors.white, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Search doctors, symptoms...',
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.white.withAlpha(180),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Upcoming appointment banner ──────────────────────────────────
            if (!_loading && _nextAppointment != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                sliver: SliverToBoxAdapter(
                  child: _AppointmentBanner(
                      appointment: _nextAppointment!),
                ),
              ),

            // ── Quick actions ───────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              sliver: SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Quick Actions',
                  onSeeAll: () {},
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  _QuickActionCard(
                    icon: Icons.video_call_rounded,
                    label: 'Consult Doctor',
                    color: AppColors.primary,
                    onTap: () =>
                        context.push(AppRoutes.videoConsultation),
                  ),
                  _QuickActionCard(
                    icon: Icons.psychology_rounded,
                    label: 'Symptom Checker',
                    color: AppColors.tertiary,
                    onTap: () =>
                        context.push(AppRoutes.aiSymptomChecker),
                  ),
                  _QuickActionCard(
                    icon: Icons.folder_rounded,
                    label: 'Health Records',
                    color: const Color(0xFF6750A4),
                    onTap: () => context.go(AppRoutes.healthRecords),
                  ),
                  _QuickActionCard(
                    icon: Icons.medication_rounded,
                    label: 'Medicine Tracker',
                    color: const Color(0xFF006A60),
                    onTap: () =>
                        context.push(AppRoutes.medicineTracker),
                  ),
                ],
              ),
            ),

            // ── Emergency banner ────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              sliver: SliverToBoxAdapter(
                child: AppCard(
                  padding: const EdgeInsets.all(20),
                  color: AppColors.errorContainer,
                  onTap: () => context.push(AppRoutes.emergency),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.error.withAlpha(20),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.sos_rounded,
                            color: AppColors.error, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Emergency SOS',
                                style: AppTypography.titleSmall
                                    .copyWith(color: AppColors.error)),
                            const SizedBox(height: 2),
                            Text(
                              'Tap to call emergency services',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppColors.error),
                    ],
                  ),
                ),
              ),
            ),

            // ── Health metrics ──────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              sliver: SliverToBoxAdapter(
                child: SectionHeader(
                  title: 'Health Overview',
                  onSeeAll: () =>
                      context.push(AppRoutes.healthMonitoring),
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.1,
                children: const [
                  MetricCard(
                    label: 'Blood Pressure',
                    value: '120/80',
                    unit: 'mmHg',
                    icon: Icons.favorite_rounded,
                    iconColor: AppColors.error,
                    trend: 'Normal',
                    trendPositive: true,
                  ),
                  MetricCard(
                    label: 'Blood Sugar',
                    value: '95',
                    unit: 'mg/dL',
                    icon: Icons.water_drop_rounded,
                    iconColor: AppColors.tertiary,
                    trend: 'Normal',
                    trendPositive: true,
                  ),
                ],
              ),
            ),

            // ── Today's medicines ───────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              sliver: SliverToBoxAdapter(
                child: SectionHeader(
                  title: "Today's Medicines",
                  onSeeAll: () =>
                      context.push(AppRoutes.medicineTracker),
                ),
              ),
            ),

            if (_loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primary)),
                ),
              )
            else if (_todayMedicines.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                sliver: SliverToBoxAdapter(
                  child: AppCard(
                    child: Text(
                      'No medicines scheduled today.',
                      style: AppTypography.bodySmall,
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final m = _todayMedicines[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          onTap: () =>
                              context.push(AppRoutes.medicineTracker),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: m.takenToday
                                      ? AppColors.tertiary.withAlpha(20)
                                      : AppColors.primary.withAlpha(20),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(Icons.medication_rounded,
                                    color: m.takenToday
                                        ? AppColors.tertiary
                                        : AppColors.primary,
                                    size: 24),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(m.name,
                                        style: AppTypography.titleSmall),
                                    const SizedBox(height: 2),
                                    Text(
                                        '${m.timing} · ${m.dosage}',
                                        style: AppTypography.bodySmall),
                                  ],
                                ),
                              ),
                              ChipTag(
                                label:
                                    m.takenToday ? 'Taken' : 'Due',
                                variant: m.takenToday
                                    ? ChipTagVariant.tertiary
                                    : ChipTagVariant.primary,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: _todayMedicines.length,
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
      bottomNavigationBar: SwasthyaBottomNav(
        currentIndex: _navIndex,
        onTap: _onNavTap,
      ),
    );
  }
}

// ── Upcoming appointment banner ────────────────────────────────────────────────

class _AppointmentBanner extends StatelessWidget {
  const _AppointmentBanner({required this.appointment});
  final AppointmentModel appointment;

  String get _dateLabel {
    final d = appointment.appointmentDate;
    final now = DateTime.now();
    final diff = d.difference(DateTime(now.year, now.month, now.day)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      color: AppColors.primaryContainer.withAlpha(120),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.calendar_today_rounded,
                color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Upcoming: ${appointment.doctorName}',
                    style: AppTypography.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '$_dateLabel · ${appointment.appointmentTime} · ${appointment.doctorSpecialty}',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
          ChipTag(
            label: appointment.status,
            variant: appointment.status == 'confirmed'
                ? ChipTagVariant.tertiary
                : ChipTagVariant.surface,
          ),
        ],
      ),
    );
  }
}

// ── Quick action card ──────────────────────────────────────────────────────────

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          Text(
            label,
            style: AppTypography.labelMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}
