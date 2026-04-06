import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/medicine_model.dart';
import '../../core/services/supabase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/swasthya_text_field.dart';

class MedicineTrackerScreen extends StatefulWidget {
  const MedicineTrackerScreen({super.key});

  @override
  State<MedicineTrackerScreen> createState() =>
      _MedicineTrackerScreenState();
}

class _MedicineTrackerScreenState
    extends State<MedicineTrackerScreen> {
  List<MedicineModel> _medicines = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMedicines();
  }

  Future<void> _loadMedicines() async {
    final list = await SupabaseService.instance.fetchMedicines();
    if (!mounted) return;
    setState(() {
      _medicines = list;
      _loading = false;
    });
  }

  // ── Stats ──────────────────────────────────────────────────────────────────
  int get _takenCount =>
      _medicines.where((m) => m.takenToday).length;
  int get _totalCount => _medicines.length;
  double get _progress =>
      _totalCount == 0 ? 0 : _takenCount / _totalCount;

  // ── Toggle taken (optimistic + Supabase) ──────────────────────────────────
  Future<void> _toggleTaken(MedicineModel m) async {
    final newValue = !m.takenToday;
    // Optimistic update
    setState(() => m.takenToday = newValue);
    // Persist to Supabase
    await SupabaseService.instance
        .toggleMedicineTaken(m.id, taken: newValue);
  }

  // ── Delete medicine ────────────────────────────────────────────────────────
  Future<void> _deleteMedicine(MedicineModel m) async {
    setState(() => _medicines.remove(m));
    await SupabaseService.instance.deleteMedicine(m.id);
  }

  // ── Add medicine bottom sheet ──────────────────────────────────────────────
  void _showAddSheet() {
    final nameCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final timingCtrl = TextEditingController();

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
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                        controller: timingCtrl,
                        hint: 'When (e.g. Morning)',
                        textInputAction: TextInputAction.done),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              GradientButton(
                label: 'Add Medicine',
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) {
                    Navigator.of(ctx).pop();
                    return;
                  }
                  Navigator.of(ctx).pop();
                  final med =
                      await SupabaseService.instance.addMedicine(
                    name: name,
                    dosage: doseCtrl.text.trim().isEmpty
                        ? '1 dose'
                        : doseCtrl.text.trim(),
                    timing: timingCtrl.text.trim().isEmpty
                        ? 'As needed'
                        : timingCtrl.text.trim(),
                  );
                  if (med != null && mounted) {
                    setState(() => _medicines.add(med));
                  }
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
    final pending = _medicines.where((m) => !m.takenToday).toList();
    final taken = _medicines.where((m) => m.takenToday).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(
        title: 'Medicine Tracker',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: _loading
          ? const Center(
              child:
                  CircularProgressIndicator(color: AppColors.primary))
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadMedicines,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // ── Progress card ────────────────────────────────────────
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Today's Progress",
                                style: AppTypography.titleSmall),
                            Text('$_takenCount / $_totalCount taken',
                                style: AppTypography.labelMedium
                                    .copyWith(
                                        color: AppColors.primary)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: _progress,
                            minHeight: 8,
                            backgroundColor:
                                AppColors.surfaceContainer,
                            valueColor:
                                const AlwaysStoppedAnimation(
                                    AppColors.primary),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _progress == 1.0
                              ? '🎉 All medicines taken for today!'
                              : '${_totalCount - _takenCount} medicines remaining',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Pending ──────────────────────────────────────────────
                  if (pending.isNotEmpty) ...[
                    SectionHeader(title: 'Pending'),
                    ...pending.map(
                      (m) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Dismissible(
                          key: Key(m.id),
                          direction: DismissDirection.endToStart,
                          background: _DeleteBackground(),
                          onDismissed: (_) => _deleteMedicine(m),
                          child: _MedicineTile(
                            medicine: m,
                            onToggle: () => _toggleTaken(m),
                          ),
                        ),
                      ),
                    ),
                  ],

                  // ── Taken ────────────────────────────────────────────────
                  if (taken.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SectionHeader(title: 'Taken'),
                    ...taken.map(
                      (m) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Dismissible(
                          key: Key(m.id),
                          direction: DismissDirection.endToStart,
                          background: _DeleteBackground(),
                          onDismissed: (_) => _deleteMedicine(m),
                          child: _MedicineTile(
                            medicine: m,
                            onToggle: () => _toggleTaken(m),
                          ),
                        ),
                      ),
                    ),
                  ],

                  if (_medicines.isEmpty)
                    Center(
                      child: Padding(
                        padding:
                            const EdgeInsets.symmetric(vertical: 32),
                        child: Column(
                          children: [
                            const Icon(Icons.medication_rounded,
                                size: 56, color: AppColors.primary),
                            const SizedBox(height: 12),
                            Text('No medicines yet',
                                style: AppTypography.titleSmall),
                            const SizedBox(height: 4),
                            Text('Tap "Add Medicine" to get started',
                                style: AppTypography.bodySmall),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 8),
                  GradientButton(
                    label: 'Add Medicine',
                    icon: Icons.add_rounded,
                    onPressed: _showAddSheet,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Swipe left on any medicine to remove it',
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.secondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }
}

// ── Delete swipe background ────────────────────────────────────────────────────

class _DeleteBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      decoration: BoxDecoration(
        color: AppColors.error.withAlpha(20),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Icon(Icons.delete_rounded,
          color: AppColors.error, size: 28),
    );
  }
}

// ── Medicine tile ──────────────────────────────────────────────────────────────

class _MedicineTile extends StatelessWidget {
  const _MedicineTile(
      {required this.medicine, required this.onToggle});
  final MedicineModel medicine;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: medicine.takenToday
                  ? AppColors.tertiary.withAlpha(20)
                  : AppColors.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.medication_rounded,
              color: medicine.takenToday
                  ? AppColors.tertiary
                  : AppColors.primary,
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
                      decoration: medicine.takenToday
                          ? TextDecoration.lineThrough
                          : null,
                      color: medicine.takenToday
                          ? AppColors.secondary
                          : AppColors.onSurface,
                    )),
                const SizedBox(height: 2),
                Text(
                  '${medicine.timing} · ${medicine.dosage}',
                  style: AppTypography.bodySmall,
                ),
                if (medicine.instructions != null &&
                    medicine.instructions!.isNotEmpty)
                  Text(
                    medicine.instructions!,
                    style: AppTypography.labelSmall.copyWith(
                        color: AppColors.secondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                label: medicine.takenToday ? 'Taken' : 'Due',
                variant: medicine.takenToday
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
                    color: medicine.takenToday
                        ? AppColors.tertiary
                        : AppColors.surfaceContainer,
                    border: medicine.takenToday
                        ? null
                        : Border.all(
                            color: AppColors.outlineVariant,
                            width: 1.5),
                  ),
                  child: medicine.takenToday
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
