import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/swasthya_text_field.dart';

// ── Data model ────────────────────────────────────────────────────────────────

class _Medicine {
  _Medicine({
    required this.id,
    required this.name,
    required this.time,
    required this.dose,
    required this.taken,
  });

  final String id;
  final String name;
  final String time;
  final String dose;
  bool taken;
}

// ── Screen ────────────────────────────────────────────────────────────────────

class MedicineTrackerScreen extends StatefulWidget {
  const MedicineTrackerScreen({super.key});

  @override
  State<MedicineTrackerScreen> createState() => _MedicineTrackerScreenState();
}

class _MedicineTrackerScreenState extends State<MedicineTrackerScreen> {
  final List<_Medicine> _medicines = [
    _Medicine(
        id: 'm1',
        name: 'Metformin 500mg',
        time: '8:00 AM',
        dose: '1 tablet',
        taken: false),
    _Medicine(
        id: 'm2',
        name: 'Amlodipine 5mg',
        time: '1:00 PM',
        dose: '1 tablet',
        taken: true),
    _Medicine(
        id: 'm3',
        name: 'Vitamin D3 60K',
        time: '9:00 PM',
        dose: '1 capsule',
        taken: false),
    _Medicine(
        id: 'm4',
        name: 'Pantoprazole 40mg',
        time: '7:30 AM',
        dose: '1 tablet',
        taken: true),
  ];

  // ── Completion stats ───────────────────────────────────────────────────────
  int get _takenCount => _medicines.where((m) => m.taken).length;
  int get _totalCount => _medicines.length;
  double get _progress => _totalCount == 0 ? 0 : _takenCount / _totalCount;

  // ── Toggle taken ───────────────────────────────────────────────────────────
  void _toggleTaken(String id) {
    setState(() {
      final m = _medicines.firstWhere((m) => m.id == id);
      m.taken = !m.taken;
    });
  }

  // ── Add medicine bottom sheet ──────────────────────────────────────────────
  void _showAddSheet() {
    final nameCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final timeCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          decoration: const BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
              Text('Add Medicine', style: AppTypography.titleMedium),
              const SizedBox(height: 20),
              SwasthyaTextField(
                  controller: nameCtrl,
                  hint: 'Medicine name & strength',
                  textInputAction: TextInputAction.next),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SwasthyaTextField(
                        controller: doseCtrl,
                        hint: 'Dose (e.g. 1 tablet)',
                        textInputAction: TextInputAction.next),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SwasthyaTextField(
                        controller: timeCtrl,
                        hint: 'Time (e.g. 8:00 AM)',
                        textInputAction: TextInputAction.done),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GradientButton(
                label: 'Add Medicine',
                onPressed: () {
                  if (nameCtrl.text.trim().isNotEmpty) {
                    setState(() {
                      _medicines.add(_Medicine(
                        id: 'm_${DateTime.now().millisecondsSinceEpoch}',
                        name: nameCtrl.text.trim(),
                        time: timeCtrl.text.trim().isEmpty
                            ? 'As needed'
                            : timeCtrl.text.trim(),
                        dose: doseCtrl.text.trim().isEmpty
                            ? '1 dose'
                            : doseCtrl.text.trim(),
                        taken: false,
                      ));
                    });
                  }
                  Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final pending = _medicines.where((m) => !m.taken).toList();
    final taken = _medicines.where((m) => m.taken).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(
        title: 'Medicine Tracker',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // ── Progress card ─────────────────────────────────────────────────
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Today's Progress",
                        style: AppTypography.titleSmall),
                    Text('$_takenCount / $_totalCount taken',
                        style: AppTypography.labelMedium
                            .copyWith(color: AppColors.primary)),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 8,
                    backgroundColor: AppColors.surfaceContainer,
                    valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _progress == 1.0
                      ? 'All medicines taken for today!'
                      : '${_totalCount - _takenCount} medicines remaining',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Pending medicines ─────────────────────────────────────────────
          if (pending.isNotEmpty) ...[
            SectionHeader(title: 'Pending'),
            ...pending.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _MedicineTile(
                    medicine: m, onToggle: () => _toggleTaken(m.id)),
              ),
            ),
          ],

          // ── Taken medicines ───────────────────────────────────────────────
          if (taken.isNotEmpty) ...[
            const SizedBox(height: 8),
            SectionHeader(title: 'Taken'),
            ...taken.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _MedicineTile(
                    medicine: m, onToggle: () => _toggleTaken(m.id)),
              ),
            ),
          ],

          const SizedBox(height: 8),
          GradientButton(
            label: 'Add Medicine',
            icon: Icons.add_rounded,
            onPressed: _showAddSheet,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ── Medicine tile ──────────────────────────────────────────────────────────────

class _MedicineTile extends StatelessWidget {
  const _MedicineTile({required this.medicine, required this.onToggle});
  final _Medicine medicine;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: medicine.taken
                  ? AppColors.tertiary.withAlpha(20)
                  : AppColors.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.medication_rounded,
              color: medicine.taken ? AppColors.tertiary : AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(medicine.name,
                    style: AppTypography.titleSmall.copyWith(
                      decoration: medicine.taken
                          ? TextDecoration.lineThrough
                          : null,
                      color: medicine.taken
                          ? AppColors.secondary
                          : AppColors.onSurface,
                    )),
                const SizedBox(height: 2),
                Text(
                  '${medicine.time} · ${medicine.dose}',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Status chip + toggle
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ChipTag(
                label: medicine.taken ? 'Taken' : 'Due',
                variant: medicine.taken
                    ? ChipTagVariant.tertiary
                    : ChipTagVariant.primary,
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: medicine.taken
                        ? AppColors.tertiary
                        : AppColors.surfaceContainer,
                    border: medicine.taken
                        ? null
                        : Border.all(
                            color: AppColors.outlineVariant, width: 1.5),
                  ),
                  child: medicine.taken
                      ? const Icon(Icons.check_rounded,
                          size: 16, color: AppColors.white)
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
