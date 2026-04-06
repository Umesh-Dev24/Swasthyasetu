/// PrescriptionUploadScreen — real image_picker + Supabase Storage + Groq vision OCR.
library;

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/supabase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/chip_tag.dart';
import '../../core/widgets/glass_app_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/section_header.dart';
import '../services/gemini_service.dart';

/// State of the prescription upload workflow.
enum _UploadState { idle, uploading, extracting, done }

class PrescriptionUploadScreen extends StatefulWidget {
  const PrescriptionUploadScreen({super.key});

  @override
  State<PrescriptionUploadScreen> createState() =>
      _PrescriptionUploadScreenState();
}

class _PrescriptionUploadScreenState extends State<PrescriptionUploadScreen> {
  _UploadState _state = _UploadState.idle;

  // Extracted field controllers (pre-filled by AI)
  final _doctorCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _diagnosisCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  // Extracted medicines from Groq OCR
  final List<ExtractedMedicineItem> _extracted = [];

  // Tracks which medicines the user has added to tracker
  final Set<int> _addedIndices = {};

  // Uploaded image public URL (null if storage upload failed)
  String? _uploadedImageUrl;

  // Saved prescription ID (set after tapping Save)
  bool _isSaving = false;

  @override
  void dispose() {
    _doctorCtrl.dispose();
    _dateCtrl.dispose();
    _diagnosisCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  // ── Pick image ─────────────────────────────────────────────────────────────

  Future<void> _pickImage(ImageSource source) async {
    Navigator.of(context).pop(); // close bottom sheet

    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (file == null) return; // user cancelled

    setState(() => _state = _UploadState.uploading);

    // Read bytes
    final Uint8List bytes = await file.readAsBytes();
    final ext = file.name.toLowerCase().endsWith('.png') ? 'png' : 'jpg';

    // Upload to Supabase Storage (graceful: null if bucket doesn't exist yet)
    _uploadedImageUrl =
        await SupabaseService.instance.uploadPrescriptionImage(bytes, ext: ext);

    setState(() => _state = _UploadState.extracting);

    // Groq vision OCR
    final result = await GeminiService.instance.extractPrescription(bytes);

    _populate(result);
  }

  void _populate(PrescriptionExtractionResult result) {
    setState(() {
      _state = _UploadState.done;
      _doctorCtrl.text = result.doctorName;
      _dateCtrl.text = result.date;
      _diagnosisCtrl.text = result.diagnosis;
      _notesCtrl.text = result.notes;
      _extracted
        ..clear()
        ..addAll(result.medicines);
      _addedIndices.clear();
    });
  }

  void _showPickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        decoration: const BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 20),
            Text('Upload Prescription', style: AppTypography.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Choose how to upload your prescription',
              style:
                  AppTypography.bodySmall.copyWith(color: AppColors.secondary),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _PickerOption(
                    icon: Icons.camera_alt_rounded,
                    label: 'Take Photo',
                    onTap: () => _pickImage(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PickerOption(
                    icon: Icons.photo_library_rounded,
                    label: 'Gallery',
                    onTap: () => _pickImage(ImageSource.gallery),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Add single medicine to tracker ─────────────────────────────────────────

  Future<void> _addMedicineToTracker(int index) async {
    final m = _extracted[index];
    final added = await SupabaseService.instance.addMedicine(
      name: m.name,
      dosage: m.dosage,
      timing: m.timing,
      frequency: m.frequency,
      instructions: m.instruction.isEmpty ? null : m.instruction,
    );
    if (!mounted) return;
    if (added != null) {
      setState(() => _addedIndices.add(index));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${m.name} added to Medicine Tracker'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not add medicine — check your connection'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ── Save prescription to Supabase ─────────────────────────────────────────

  Future<void> _savePrescription() async {
    setState(() => _isSaving = true);

    final prescriptionId = await SupabaseService.instance.savePrescription(
      doctorName: _doctorCtrl.text.trim(),
      diagnosis: _diagnosisCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      imageUrl: _uploadedImageUrl,
    );

    if (!mounted) return;

    if (prescriptionId != null && _extracted.isNotEmpty) {
      // Auto-save all extracted medicines linked to this prescription
      final meds = _extracted
          .map((m) => {
                'name': m.name,
                'dosage': m.dosage,
                'frequency': m.frequency,
                'timing': m.timing,
                'instruction': m.instruction,
              })
          .toList();
      await SupabaseService.instance.addMedicinesFromPrescription(
        prescriptionId: prescriptionId,
        medicines: meds,
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          prescriptionId != null
              ? 'Prescription saved to Health Records'
              : 'Saved locally — sync when online',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).maybePop();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlassAppBar(
        title: 'Upload Prescription',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Upload area ────────────────────────────────────────────────
            GestureDetector(
              onTap: _state == _UploadState.idle || _state == _UploadState.done
                  ? _showPickerSheet
                  : null,
              child: AppCard(
                color: AppColors.surfaceContainer,
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    if (_state == _UploadState.uploading ||
                        _state == _UploadState.extracting) ...[
                      const SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor:
                              AlwaysStoppedAnimation(AppColors.primary),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _state == _UploadState.uploading
                            ? 'Uploading…'
                            : 'Extracting with AI…',
                        style: AppTypography.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _state == _UploadState.uploading
                            ? 'Please wait'
                            : 'Reading prescription details',
                        style: AppTypography.bodySmall,
                      ),
                    ] else if (_state == _UploadState.done) ...[
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.tertiary.withAlpha(20),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check_circle_rounded,
                            color: AppColors.tertiary, size: 32),
                      ),
                      const SizedBox(height: 12),
                      Text('Prescription Scanned!',
                          style: AppTypography.titleSmall),
                      const SizedBox(height: 4),
                      Text('Tap to replace image',
                          style: AppTypography.bodySmall),
                    ] else ...[
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withAlpha(15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.upload_rounded,
                            color: AppColors.primary, size: 28),
                      ),
                      const SizedBox(height: 12),
                      Text('Upload Prescription',
                          style: AppTypography.titleSmall),
                      const SizedBox(height: 4),
                      Text('Camera · Gallery',
                          style: AppTypography.bodySmall),
                    ],
                  ],
                ),
              ),
            ),

            // ── Extracted data ─────────────────────────────────────────────
            if (_state == _UploadState.done) ...[
              const SizedBox(height: 28),
              Row(
                children: [
                  Text('Extracted Details', style: AppTypography.titleMedium),
                  const SizedBox(width: 10),
                  ChipTag(
                    label: 'AI Powered',
                    variant: ChipTagVariant.primary,
                    leadingIcon: Icons.auto_awesome_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Review and correct the extracted information before saving',
                style: AppTypography.bodySmall
                    .copyWith(color: AppColors.secondary),
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FormField(
                        label: 'Prescribed By', controller: _doctorCtrl),
                    const _FieldDivider(),
                    _FormField(label: 'Date', controller: _dateCtrl),
                    const _FieldDivider(),
                    _FormField(
                        label: 'Diagnosis', controller: _diagnosisCtrl),
                    const _FieldDivider(),
                    _FormField(
                        label: 'Doctor Notes',
                        controller: _notesCtrl,
                        maxLines: 3),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              SectionHeader(
                  title: 'Medicines Prescribed (${_extracted.length})'),
              if (_extracted.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No medicines extracted — add them manually in the Medicine Tracker.',
                    style: AppTypography.bodySmall
                        .copyWith(color: AppColors.secondary),
                  ),
                ),
              ..._extracted.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withAlpha(15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.medication_rounded,
                                  color: AppColors.primary, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(entry.value.name,
                                      style: AppTypography.titleSmall),
                                  const SizedBox(height: 2),
                                  Text(
                                    entry.value.instruction.isNotEmpty
                                        ? entry.value.instruction
                                        : '${entry.value.frequency} · ${entry.value.timing}',
                                    style: AppTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            _addedIndices.contains(entry.key)
                                ? const Icon(Icons.check_circle_rounded,
                                    color: AppColors.tertiary, size: 22)
                                : IconButton(
                                    icon: const Icon(
                                        Icons.add_circle_outline_rounded,
                                        color: AppColors.primary),
                                    tooltip: 'Add to Medicine Tracker',
                                    onPressed: () =>
                                        _addMedicineToTracker(entry.key),
                                  ),
                          ],
                        ),
                      ),
                    ),
                  ),

              const SizedBox(height: 24),
              GradientButton(
                label: _isSaving ? 'Saving…' : 'Save to Health Records',
                icon: Icons.save_rounded,
                onPressed: _isSaving ? null : _savePrescription,
              ),
              const SizedBox(height: 12),
              AppCard(
                color: AppColors.surfaceContainerHigh,
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 14, color: AppColors.secondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'AI extraction may not be 100% accurate. '
                        'Please verify all details before saving.',
                        style: AppTypography.labelSmall
                            .copyWith(color: AppColors.secondary),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_state == _UploadState.idle) ...[
              const SizedBox(height: 24),
              _HowItWorksCard(),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ────────────────────────────────────────────────────────────────

class _PickerOption extends StatelessWidget {
  const _PickerOption(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 28),
            const SizedBox(height: 8),
            Text(label, style: AppTypography.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  const _FormField(
      {required this.label, required this.controller, this.maxLines = 1});
  final String label;
  final TextEditingController controller;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  AppTypography.labelSmall.copyWith(color: AppColors.secondary)),
          const SizedBox(height: 4),
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            style: AppTypography.bodyMedium,
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              contentPadding: EdgeInsets.zero,
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldDivider extends StatelessWidget {
  const _FieldDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Divider(height: 1, color: AppColors.surfaceContainerHigh),
    );
  }
}

class _HowItWorksCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const steps = [
      (
        icon: Icons.camera_alt_rounded,
        text: 'Photograph or upload your prescription'
      ),
      (
        icon: Icons.auto_awesome_rounded,
        text: 'AI reads and extracts medicine details'
      ),
      (
        icon: Icons.edit_note_rounded,
        text: 'Review and correct extracted info'
      ),
      (icon: Icons.save_rounded, text: 'Save to your Health Records'),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('How it works', style: AppTypography.titleSmall),
          const SizedBox(height: 16),
          ...steps.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(s.icon, color: AppColors.primary, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(s.text, style: AppTypography.bodyMedium)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
