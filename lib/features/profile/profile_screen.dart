import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/appointment_model.dart';
import '../../core/router/app_router.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/bottom_nav_bar.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/section_header.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;
  List<AppointmentModel> _appointments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final results = await Future.wait([
      SupabaseService.instance.fetchUserProfile(),
      SupabaseService.instance.fetchAppointments(),
    ]);
    if (!mounted) return;
    setState(() {
      _user = results[0] as Map<String, dynamic>?;
      _appointments = results[1] as List<AppointmentModel>;
      _loading = false;
    });
  }

  String get _userName =>
      _user?['name'] as String? ?? 'Guest User';
  String get _userPhone =>
      _user?['phone'] as String? ?? 'Not set';
  String get _bloodGroup =>
      _user?['blood_group'] as String? ?? '—';
  String get _language =>
      (_user?['preferred_language'] as String? ?? 'en') == 'en'
          ? 'English'
          : _user?['preferred_language'] as String? ?? 'English';

  String get _initial =>
      _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U';

  List<AppointmentModel> get _upcoming =>
      _appointments.where((a) => a.isUpcoming).toList();
  List<AppointmentModel> get _past =>
      _appointments.where((a) => a.isPast).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            // ── Profile header ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Container(
                padding:
                    const EdgeInsets.fromLTRB(24, 56, 24, 32),
                decoration: const BoxDecoration(
                  gradient: AppGradients.hero,
                  borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(32)),
                ),
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.white))
                    : Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 36,
                                backgroundColor:
                                    AppColors.white.withAlpha(40),
                                child: Text(
                                  _initial,
                                  style: AppTypography.headlineMedium
                                      .copyWith(
                                          color: AppColors.white),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(_userName,
                                        style: AppTypography
                                            .titleMedium
                                            .copyWith(
                                                color:
                                                    AppColors.white)),
                                    const SizedBox(height: 4),
                                    Text(_userPhone,
                                        style: AppTypography.bodySmall
                                            .copyWith(
                                                color: AppColors.white
                                                    .withAlpha(200))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          // Quick stats
                          Row(
                            children: [
                              _StatChip(
                                  label: 'Blood',
                                  value: _bloodGroup),
                              const SizedBox(width: 12),
                              _StatChip(
                                  label: 'Appointments',
                                  value:
                                      '${_appointments.length}'),
                              const SizedBox(width: 12),
                              _StatChip(
                                  label: 'Language',
                                  value: _language),
                            ],
                          ),
                        ],
                      ),
              ),
            ),

            // ── Upcoming appointments ────────────────────────────────────────
            if (!_loading && _upcoming.isNotEmpty) ...[
              SliverPadding(
                padding:
                    const EdgeInsets.fromLTRB(24, 28, 24, 0),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Upcoming Appointments',
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _AppointmentTile(
                          appointment: _upcoming[i]),
                    ),
                    childCount: _upcoming.length,
                  ),
                ),
              ),
            ],

            // ── Past appointments ────────────────────────────────────────────
            if (!_loading && _past.isNotEmpty) ...[
              SliverPadding(
                padding:
                    const EdgeInsets.fromLTRB(24, 20, 24, 0),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(title: 'Past Appointments'),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child:
                          _AppointmentTile(appointment: _past[i]),
                    ),
                    childCount: _past.length,
                  ),
                ),
              ),
            ],

            // ── Settings ─────────────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    _ProfileSection(title: 'Account', items: [
                      _ProfileTile(
                          icon: Icons.person_outline_rounded,
                          label: 'Personal Info'),
                      _ProfileTile(
                          icon: Icons.medical_information_outlined,
                          label: 'Medical Info'),
                      _ProfileTile(
                          icon:
                              Icons.contact_emergency_outlined,
                          label: 'Emergency Contacts'),
                    ]),
                    const SizedBox(height: 20),
                    _ProfileSection(title: 'Preferences', items: [
                      _ProfileTile(
                          icon: Icons.language_rounded,
                          label: 'Language',
                          trailing: _language,
                          onTap: () =>
                              context.go(AppRoutes.language)),
                      _ProfileTile(
                          icon: Icons.notifications_outlined,
                          label: 'Notifications'),
                      _ProfileTile(
                          icon: Icons.privacy_tip_outlined,
                          label: 'Privacy'),
                    ]),
                    const SizedBox(height: 20),
                    _ProfileSection(title: 'Support', items: [
                      _ProfileTile(
                          icon: Icons.help_outline_rounded,
                          label: 'Help & FAQ'),
                      _ProfileTile(
                          icon: Icons.info_outline_rounded,
                          label: 'About'),
                      _ProfileTile(
                          icon: Icons.logout_rounded,
                          label: 'Sign Out',
                          textColor: AppColors.error),
                    ]),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SwasthyaBottomNav(
        currentIndex: 3,
        onTap: (i) {
          if (i == 0) context.go(AppRoutes.home);
          if (i == 1) context.go(AppRoutes.aiChatbot);
          if (i == 2) context.go(AppRoutes.healthRecords);
        },
      ),
    );
  }
}

// ── Stat chip ──────────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white.withAlpha(25),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value,
                style: AppTypography.titleSmall
                    .copyWith(color: AppColors.white)),
            Text(label,
                style: AppTypography.labelSmall
                    .copyWith(color: AppColors.white.withAlpha(180))),
          ],
        ),
      ),
    );
  }
}

// ── Appointment tile ───────────────────────────────────────────────────────────

class _AppointmentTile extends StatelessWidget {
  const _AppointmentTile({required this.appointment});
  final AppointmentModel appointment;

  Color get _statusColor {
    return switch (appointment.status) {
      'confirmed' => AppColors.tertiary,
      'completed' => AppColors.secondary,
      'cancelled' || 'rejected' => AppColors.error,
      _ => AppColors.primary,
    };
  }

  ChipTagVariant get _chipVariant {
    return switch (appointment.status) {
      'confirmed' => ChipTagVariant.tertiary,
      _ => ChipTagVariant.surface,
    };
  }

  @override
  Widget build(BuildContext context) {
    final d = appointment.appointmentDate;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _statusColor.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.video_call_rounded,
                color: _statusColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(appointment.doctorName,
                    style: AppTypography.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${appointment.doctorSpecialty}  ·  '
                  '${d.day}/${d.month}/${d.year}  ·  '
                  '${appointment.appointmentTime}',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
          ChipTag(
            label: appointment.status,
            variant: _chipVariant,
          ),
        ],
      ),
    );
  }
}

// ── Profile section / tile ─────────────────────────────────────────────────────

class _ProfileSection extends StatelessWidget {
  const _ProfileSection(
      {required this.title, required this.items});
  final String title;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(title,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.secondary,
                letterSpacing: 1,
              )),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: items),
        ),
      ],
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.label,
    this.trailing,
    this.textColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? trailing;
  final Color? textColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon,
          color: textColor ?? AppColors.onSurfaceVariant,
          size: 22),
      title: Text(label,
          style: AppTypography.bodyMedium
              .copyWith(color: textColor)),
      trailing: trailing != null
          ? Text(trailing!,
              style: AppTypography.labelSmall
                  .copyWith(color: AppColors.primary))
          : const Icon(Icons.chevron_right_rounded,
              color: AppColors.outlineVariant, size: 20),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
          horizontal: 20, vertical: 4),
    );
  }
}
