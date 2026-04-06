import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/bottom_nav_bar.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/section_header.dart';

class HealthRecordsScreen extends StatefulWidget {
  const HealthRecordsScreen({super.key});

  @override
  State<HealthRecordsScreen> createState() =>
      _HealthRecordsScreenState();
}

class _HealthRecordsScreenState
    extends State<HealthRecordsScreen> {
  List<Map<String, dynamic>> _prescriptions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPrescriptions();
  }

  Future<void> _loadPrescriptions() async {
    final list =
        await SupabaseService.instance.fetchPrescriptions();
    if (!mounted) return;
    setState(() {
      _prescriptions = list;
      _loading = false;
    });
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _doctorName(Map<String, dynamic> p) {
    final d = p['doctors'] as Map<String, dynamic>? ?? {};
    final u = d['users'] as Map<String, dynamic>? ?? {};
    return u['name'] as String? ?? 'Unknown Doctor';
  }

  String _specialty(Map<String, dynamic> p) {
    final d = p['doctors'] as Map<String, dynamic>? ?? {};
    return d['specialization'] as String? ?? '';
  }

  String _dateLabel(Map<String, dynamic> p) {
    final raw = p['created_at'] as String?;
    if (raw == null) return '';
    final d = DateTime.tryParse(raw);
    if (d == null) return '';
    return '${d.day}/${d.month}/${d.year}';
  }

  List<String> _medicineNames(Map<String, dynamic> p) {
    final meds = p['medicines'] as List<dynamic>? ?? [];
    return meds
        .map((m) => (m as Map<String, dynamic>)['name']
            as String? ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(title: 'Health Records'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadPrescriptions,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // ── Upload CTA ───────────────────────────────────────────────
            AppCard(
              color: AppColors.primaryContainer.withAlpha(120),
              padding: const EdgeInsets.all(16),
              onTap: () =>
                  context.push(AppRoutes.prescriptionUpload),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.upload_rounded,
                        color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text('Upload Prescription',
                            style: AppTypography.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          'AI extracts medicine details automatically',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.primary),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Prescriptions from Supabase ──────────────────────────────
            SectionHeader(
              title: 'Prescriptions',
              onSeeAll: () {},
            ),

            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: CircularProgressIndicator(
                      color: AppColors.primary),
                ),
              )
            else if (_prescriptions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text('No prescriptions yet.',
                      style: TextStyle(color: AppColors.secondary)),
                ),
              )
            else
              ..._prescriptions.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _PrescriptionCard(
                    doctorName: _doctorName(p),
                    specialty: _specialty(p),
                    date: _dateLabel(p),
                    medicines: _medicineNames(p),
                    instructions:
                        p['general_instructions'] as String?,
                    followUp: p['follow_up_date'] != null
                        ? () {
                            final d = DateTime.tryParse(
                                p['follow_up_date'] as String);
                            if (d == null) return null;
                            return '${d.day}/${d.month}/${d.year}';
                          }()
                        : null,
                  ),
                ),
              ),

            // ── Other records (static for now) ───────────────────────────
            const SizedBox(height: 8),
            SectionHeader(title: 'Other Records'),
            ..._staticRecords.map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  onTap: () {},
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: r.color.withAlpha(20),
                          borderRadius:
                              BorderRadius.circular(12),
                        ),
                        child: Icon(r.icon,
                            color: r.color, size: 24),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(r.title,
                                style:
                                    AppTypography.titleSmall),
                            const SizedBox(height: 2),
                            Text(r.date,
                                style:
                                    AppTypography.bodySmall),
                          ],
                        ),
                      ),
                      ChipTag(label: r.type),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),
            GradientButton(
              label: 'Upload New Document',
              icon: Icons.add_rounded,
              onPressed: () =>
                  context.push(AppRoutes.prescriptionUpload),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      bottomNavigationBar: SwasthyaBottomNav(
        currentIndex: 2,
        onTap: (i) {
          if (i == 0) context.go(AppRoutes.home);
          if (i == 1) context.go(AppRoutes.aiChatbot);
          if (i == 3) context.go(AppRoutes.profile);
        },
      ),
    );
  }
}

// ── Prescription card ──────────────────────────────────────────────────────────

class _PrescriptionCard extends StatefulWidget {
  const _PrescriptionCard({
    required this.doctorName,
    required this.specialty,
    required this.date,
    required this.medicines,
    this.instructions,
    this.followUp,
  });

  final String doctorName;
  final String specialty;
  final String date;
  final List<String> medicines;
  final String? instructions;
  final String? followUp;

  @override
  State<_PrescriptionCard> createState() =>
      _PrescriptionCardState();
}

class _PrescriptionCardState extends State<_PrescriptionCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: () => setState(() => _expanded = !_expanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.medication_rounded,
                    color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.doctorName,
                        style: AppTypography.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.specialty}  ·  ${widget.date}',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              ChipTag(
                label: 'Rx',
                variant: ChipTagVariant.primary,
              ),
              const SizedBox(width: 8),
              Icon(
                _expanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                color: AppColors.secondary,
                size: 20,
              ),
            ],
          ),
          if (_expanded) ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text('Medicines',
                style: AppTypography.labelMedium.copyWith(
                    color: AppColors.secondary,
                    letterSpacing: 0.5)),
            const SizedBox(height: 8),
            ...widget.medicines.map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.circle,
                          size: 6, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(m,
                            style: AppTypography.bodyMedium),
                      ),
                    ],
                  ),
                )),
            if (widget.instructions != null) ...[
              const SizedBox(height: 12),
              Text('Instructions',
                  style: AppTypography.labelMedium.copyWith(
                      color: AppColors.secondary,
                      letterSpacing: 0.5)),
              const SizedBox(height: 4),
              Text(widget.instructions!,
                  style: AppTypography.bodySmall
                      .copyWith(height: 1.5)),
            ],
            if (widget.followUp != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.calendar_today_rounded,
                      size: 14, color: AppColors.tertiary),
                  const SizedBox(width: 6),
                  Text('Follow-up: ${widget.followUp}',
                      style: AppTypography.labelSmall.copyWith(
                          color: AppColors.tertiary)),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

// ── Static records ─────────────────────────────────────────────────────────────

typedef _Record = ({
  String title,
  String date,
  String type,
  IconData icon,
  Color color,
});

const List<_Record> _staticRecords = [
  (
    title: 'Blood Test Report',
    date: '28 Mar 2026',
    type: 'Lab',
    icon: Icons.science_rounded,
    color: AppColors.tertiary,
  ),
  (
    title: 'Chest X-Ray',
    date: '10 Mar 2026',
    type: 'Scan',
    icon: Icons.image_rounded,
    color: Color(0xFF6750A4),
  ),
];
