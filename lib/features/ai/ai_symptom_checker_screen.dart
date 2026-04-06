/// AiSymptomCheckerScreen — multilingual AI symptom analysis with voice input.
///
/// Voice: Groq Whisper (auto-detects Telugu / Hindi / English — no device
///        language packs needed, works on emulators too).
/// AI:    GeminiService → Groq LLaMA 3.3 70B
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/gradient_button.dart';
import '../services/gemini_service.dart';

// ── Language config ────────────────────────────────────────────────────────────

class _LangConfig {
  const _LangConfig({
    required this.code,
    required this.label,
    required this.hint,
  });
  final String code;
  final String label;
  final String hint;
}

const _languages = [
  _LangConfig(
    code: 'EN',
    label: 'English',
    hint: 'e.g. I have fever and headache since 2 days...',
  ),
  _LangConfig(
    code: 'हिंदी',
    label: 'Hindi',
    hint: 'जैसे: मुझे 2 दिन से बुखार और सिरदर्द है...',
  ),
  _LangConfig(
    code: 'తెలుగు',
    label: 'Telugu',
    hint: 'ఉదా: నాకు 2 రోజులుగా జ్వరం మరియు తలనొప్పి ఉంది...',
  ),
];

// ── Screen ─────────────────────────────────────────────────────────────────────

class AiSymptomCheckerScreen extends StatefulWidget {
  const AiSymptomCheckerScreen({super.key});

  @override
  State<AiSymptomCheckerScreen> createState() => _AiSymptomCheckerScreenState();
}

class _AiSymptomCheckerScreenState extends State<AiSymptomCheckerScreen>
    with TickerProviderStateMixin {
  // ── Controllers ────────────────────────────────────────────────────────────
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  late AnimationController _micPulseCtrl;
  late Animation<double> _micPulse;

  // ── Recorder (Groq Whisper) ────────────────────────────────────────────────
  final _recorder = AudioRecorder();
  bool _isRecording = false;
  bool _isTranscribing = false;
  String? _recordingPath;

  // ── State ──────────────────────────────────────────────────────────────────
  int _langIndex = 0;
  bool _isLoading = false;
  SymptomAnalysisResult? _result;
  String? _errorMessage;

  _LangConfig get _lang => _languages[_langIndex];
  bool get _canAnalyse => _textController.text.trim().isNotEmpty;
  bool get _micBusy => _isRecording || _isTranscribing;

  @override
  void initState() {
    super.initState();
    _micPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _micPulse = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _micPulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _micPulseCtrl.dispose();
    _recorder.dispose();
    super.dispose();
  }

  // ── Mic: record → Groq Whisper → text ─────────────────────────────────────

  Future<void> _toggleMic() async {
    if (_isTranscribing) return; // don't interrupt transcription

    if (_isRecording) {
      await _stopAndTranscribe();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    // Request microphone permission
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Microphone permission denied. Please enable it in Settings.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Temp file path for the recording
    final dir = await getTemporaryDirectory();
    _recordingPath =
        '${dir.path}/symptom_${DateTime.now().millisecondsSinceEpoch}.m4a';

    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 16000,
          numChannels: 1,
          bitRate: 32000,
        ),
        path: _recordingPath!,
      );
      if (mounted) setState(() => _isRecording = true);
    } catch (e) {
      debugPrint('[Recorder] start error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not start recording: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _stopAndTranscribe() async {
    setState(() {
      _isRecording = false;
      _isTranscribing = true;
    });

    try {
      final path = await _recorder.stop();
      if (path == null) {
        setState(() => _isTranscribing = false);
        return;
      }

      final file = File(path);
      if (!file.existsSync()) {
        setState(() => _isTranscribing = false);
        return;
      }

      final bytes = await file.readAsBytes();
      debugPrint('[Recorder] recorded ${bytes.length} bytes → sending to Whisper');

      // Minimum sanity: Groq rejects very short clips (< ~0.5s)
      if (bytes.length < 4096) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Recording too short — please speak for at least 1 second'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        setState(() => _isTranscribing = false);
        return;
      }

      final transcribed =
          await GeminiService.instance.transcribeAudio(bytes);

      if (mounted) {
        setState(() {
          _isTranscribing = false;
          if (transcribed.isNotEmpty) {
            // Append to existing text (user may have typed something already)
            final existing = _textController.text.trim();
            _textController.text =
                existing.isEmpty ? transcribed : '$existing $transcribed';
            _textController.selection = TextSelection.fromPosition(
              TextPosition(offset: _textController.text.length),
            );
          }
        });
      }

      // Clean up temp file
      try {
        await file.delete();
      } catch (_) {}
    } catch (e) {
      debugPrint('[Whisper] transcription error: $e');
      if (mounted) {
        setState(() => _isTranscribing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not transcribe: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ── Analyse ────────────────────────────────────────────────────────────────

  Future<void> _analyse() async {
    if (!_canAnalyse) return;

    // Stop recording if still active
    if (_isRecording) {
      await _recorder.stop();
      setState(() => _isRecording = false);
    }

    setState(() {
      _isLoading = true;
      _result = null;
      _errorMessage = null;
    });

    await Future.delayed(const Duration(milliseconds: 100));
    _scrollToBottom();

    try {
      final lang =
          [Language.english, Language.hindi, Language.telugu][_langIndex];
      final res = await GeminiService.instance.analyzeSymptoms(
        _textController.text.trim(),
        language: lang,
      );
      if (mounted) {
        setState(() {
          _isLoading = false;
          _result = res;
        });
        await Future.delayed(const Duration(milliseconds: 150));
        _scrollToBottom();
      }
    } catch (e) {
      debugPrint('[SymptomChecker] analyse error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Analysis failed: ${e.toString().replaceAll('Exception: ', '')}. '
              'Check internet connection and try again.';
        });
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
      );
    }
  }

  void _reset() {
    if (_isRecording) {
      _recorder.stop();
    }
    setState(() {
      _textController.clear();
      _result = null;
      _errorMessage = null;
      _isRecording = false;
      _isTranscribing = false;
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_rounded, color: AppColors.onSurface),
          onPressed: () => context.pop(),
        ),
        actions: _result != null
            ? [
                IconButton(
                  icon: const Icon(Icons.refresh_rounded,
                      color: AppColors.secondary),
                  tooltip: 'Start over',
                  onPressed: _reset,
                ),
              ]
            : null,
      ),
      body: Column(
        children: [
          // ── Scrollable content ─────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _GradientHeading(),
                  const SizedBox(height: 6),
                  Text(
                    'Speak or type in English, हिंदी or తెలుగు',
                    style: AppTypography.bodySmall
                        .copyWith(color: AppColors.secondary),
                  ),
                  const SizedBox(height: 24),

                  // ── Language selector ────────────────────────────────────
                  Row(
                    children: List.generate(_languages.length, (i) {
                      final active = i == _langIndex;
                      return Padding(
                        padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                        child: GestureDetector(
                          onTap: () => setState(() => _langIndex = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: active ? AppGradients.primary : null,
                              color: active
                                  ? null
                                  : AppColors.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: active
                                    ? Colors.transparent
                                    : AppColors.outlineVariant,
                              ),
                            ),
                            child: Text(
                              _languages[i].code,
                              style: AppTypography.labelMedium.copyWith(
                                color: active
                                    ? AppColors.white
                                    : AppColors.onSurface,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),

                  // ── Input card with mic ──────────────────────────────────
                  _InputCard(
                    controller: _textController,
                    hint: _lang.hint,
                    isRecording: _isRecording,
                    isTranscribing: _isTranscribing,
                    micPulse: _micPulse,
                    onMicTap: _micBusy && !_isRecording ? null : _toggleMic,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),

                  // ── Analyse button ───────────────────────────────────────
                  GradientButton(
                    label: _isLoading ? 'Analysing…' : 'Check Symptoms',
                    icon: _isLoading ? null : Icons.search_rounded,
                    isLoading: _isLoading,
                    onPressed: _canAnalyse && !_isLoading && !_micBusy
                        ? _analyse
                        : null,
                  ),

                  // ── Error ────────────────────────────────────────────────
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    _ErrorBanner(message: _errorMessage!, onRetry: _analyse),
                  ],

                  // ── Loading shimmer ──────────────────────────────────────
                  if (_isLoading) ...[
                    const SizedBox(height: 28),
                    _LoadingBento(),
                  ],

                  // ── Bento results ────────────────────────────────────────
                  if (_result != null) ...[
                    const SizedBox(height: 28),
                    _BentoResults(result: _result!),
                  ],

                  // ── How it works (idle state) ────────────────────────────
                  if (!_isLoading && _result == null && _errorMessage == null) ...[
                    const SizedBox(height: 28),
                    _HowItWorksCard(),
                  ],
                ],
              ),
            ),
          ),

          // ── Sticky "Consult Doctor" CTA ──────────────────────────────────
          if (_result != null)
            _StickyConsultButton(onTap: () {
              context.push(AppRoutes.videoConsultation);
            }),
        ],
      ),
    );
  }
}

// ── Gradient heading ───────────────────────────────────────────────────────────

class _GradientHeading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("What's", style: AppTypography.headlineMedium),
        ShaderMask(
          shaderCallback: (bounds) => AppGradients.primary.createShader(bounds),
          child: Text(
            'bothering you?',
            style: AppTypography.headlineMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Input card ─────────────────────────────────────────────────────────────────

class _InputCard extends StatelessWidget {
  const _InputCard({
    required this.controller,
    required this.hint,
    required this.isRecording,
    required this.isTranscribing,
    required this.micPulse,
    required this.onMicTap,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final bool isRecording;
  final bool isTranscribing;
  final Animation<double> micPulse;
  final VoidCallback? onMicTap;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.ambient,
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status indicator
          if (isRecording || isTranscribing)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  if (isRecording)
                    _PulsingDot()
                  else
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                  const SizedBox(width: 6),
                  Text(
                    isRecording
                        ? 'Recording… tap mic to stop'
                        : 'Transcribing with Groq Whisper…',
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.primary),
                  ),
                ],
              ),
            ),

          // Text field
          TextField(
            controller: controller,
            minLines: 3,
            maxLines: 5,
            onChanged: onChanged,
            style: AppTypography.bodyMedium,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTypography.bodyMedium
                  .copyWith(color: AppColors.secondary.withAlpha(140)),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              contentPadding: EdgeInsets.zero,
              isDense: true,
            ),
          ),

          const SizedBox(height: 8),

          // Bottom row: word count + mic
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                controller.text.isEmpty
                    ? 'Speak or type your symptoms'
                    : '${controller.text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length} word${controller.text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length == 1 ? '' : 's'}',
                style: AppTypography.labelSmall
                    .copyWith(color: AppColors.secondary),
              ),
              // Mic button
              AnimatedBuilder(
                animation: micPulse,
                builder: (context, _) {
                  return GestureDetector(
                    onTap: onMicTap,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: isRecording ? AppGradients.primary : null,
                        color: isRecording
                            ? null
                            : AppColors.surfaceContainer,
                        shape: BoxShape.circle,
                        boxShadow: isRecording
                            ? [
                                BoxShadow(
                                  color: AppColors.primary.withAlpha(
                                      (100 * micPulse.value).round()),
                                  blurRadius: 20 * micPulse.value,
                                  spreadRadius: 4 * micPulse.value,
                                ),
                              ]
                            : [],
                      ),
                      child: isTranscribing
                          ? const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(
                                      AppColors.primary),
                                ),
                              ),
                            )
                          : Icon(
                              isRecording
                                  ? Icons.stop_rounded
                                  : Icons.mic_none_rounded,
                              color: isRecording
                                  ? AppColors.white
                                  : AppColors.primary,
                              size: 22,
                            ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Pulsing red dot (recording indicator) ─────────────────────────────────────

class _PulsingDot extends StatefulWidget {
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
          ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: AppColors.error.withAlpha((_ctrl.value * 255).round()),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// ── Loading bento skeleton ─────────────────────────────────────────────────────

class _LoadingBento extends StatefulWidget {
  @override
  State<_LoadingBento> createState() => _LoadingBentoState();
}

class _LoadingBentoState extends State<_LoadingBento>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerCtrl;
  late Animation<double> _shimmer;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 1))
          ..repeat(reverse: true);
    _shimmer = Tween<double>(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _shimmerCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(AppColors.primary),
                ),
              ),
              const SizedBox(width: 10),
              Text('AI is analysing your symptoms…',
                  style: AppTypography.titleSmall),
            ],
          ),
          const SizedBox(height: 16),
          _SkeletonCard(height: 80, opacity: _shimmer.value),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: _SkeletonCard(
                    height: 100, opacity: _shimmer.value * 0.8)),
            const SizedBox(width: 10),
            Expanded(
                child: _SkeletonCard(
                    height: 100, opacity: _shimmer.value * 0.6)),
          ]),
          const SizedBox(height: 10),
          _SkeletonCard(height: 60, opacity: _shimmer.value * 0.7),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.height, required this.opacity});
  final double height;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

// ── Bento results ──────────────────────────────────────────────────────────────

class _BentoResults extends StatelessWidget {
  const _BentoResults({required this.result});
  final SymptomAnalysisResult result;

  Color get _severityBg => switch (result.severity) {
        'high' || 'critical' => AppColors.error.withAlpha(20),
        'moderate' => const Color(0xFFFFF8E1),
        _ => AppColors.tertiary.withAlpha(15),
      };

  Color get _severityColor => switch (result.severity) {
        'high' || 'critical' => AppColors.error,
        'moderate' => const Color(0xFFF59E0B),
        _ => AppColors.tertiary,
      };

  String get _severityLabel => switch (result.severity) {
        'critical' => 'Critical — Emergency',
        'high' => 'High — Urgent',
        'moderate' => 'Moderate',
        _ => 'Mild',
      };

  IconData get _severityIcon => switch (result.severity) {
        'critical' || 'high' => Icons.warning_rounded,
        'moderate' => Icons.info_rounded,
        _ => Icons.check_circle_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('AI Analysis', style: AppTypography.titleMedium),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                gradient: AppGradients.primary,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      color: Colors.white, size: 11),
                  const SizedBox(width: 4),
                  Text('Groq AI',
                      style: AppTypography.labelSmall
                          .copyWith(color: Colors.white)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Condition card
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.ambient,
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration:
                      const BoxDecoration(gradient: AppGradients.primary),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('POSSIBLE CONDITION',
                            style: AppTypography.labelSmall
                                .copyWith(color: AppColors.secondary)),
                        const SizedBox(height: 4),
                        Text(
                          result.possibleConditions.isNotEmpty
                              ? result.possibleConditions.first
                              : 'Unknown',
                          style: AppTypography.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          result.summary,
                          style:
                              AppTypography.bodySmall.copyWith(height: 1.5),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (result.possibleConditions.length > 1) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            children: result.possibleConditions
                                .skip(1)
                                .map((c) => _SmallPill(c))
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Severity + Action row
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _severityBg,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppShadows.ambient,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(_severityIcon, color: _severityColor, size: 26),
                    const SizedBox(height: 10),
                    Text('Severity',
                        style: AppTypography.labelSmall
                            .copyWith(color: _severityColor.withAlpha(180))),
                    const SizedBox(height: 2),
                    Text(_severityLabel,
                        style: AppTypography.titleSmall
                            .copyWith(color: _severityColor)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.tertiary.withAlpha(15),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppShadows.ambient,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.medical_services_rounded,
                        color: AppColors.tertiary, size: 26),
                    const SizedBox(height: 10),
                    Text('Next Step',
                        style: AppTypography.labelSmall.copyWith(
                            color: AppColors.tertiary.withAlpha(180))),
                    const SizedBox(height: 2),
                    Text(
                      result.urgency == 'emergency'
                          ? 'Emergency Care'
                          : result.urgency == 'urgent-care'
                              ? 'Consult Doctor'
                              : 'Home Care',
                      style: AppTypography.titleSmall
                          .copyWith(color: AppColors.tertiary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Recommendation card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.ambient,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.tips_and_updates_rounded,
                      color: AppColors.primary, size: 18),
                  const SizedBox(width: 6),
                  Text('Recommendation',
                      style: AppTypography.labelMedium
                          .copyWith(color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                result.recommendation,
                style: AppTypography.bodyMedium.copyWith(height: 1.6),
              ),
              if (result.firstAidTips.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...result.firstAidTips.map(
                  (tip) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.circle,
                            size: 6,
                            color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(tip,
                                style: AppTypography.bodySmall
                                    .copyWith(height: 1.5))),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Disclaimer
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded,
                  size: 14, color: AppColors.secondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.disclaimer,
                  style: AppTypography.labelSmall
                      .copyWith(color: AppColors.secondary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Sticky consult button ──────────────────────────────────────────────────────

class _StickyConsultButton extends StatelessWidget {
  const _StickyConsultButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          24, 12, 24, MediaQuery.of(context).padding.bottom + 16),
      decoration: BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: GradientButton(
        label: 'Consult a Doctor Now',
        icon: Icons.video_call_rounded,
        onPressed: onTap,
      ),
    );
  }
}

// ── Error banner ───────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: AppTypography.bodySmall)),
          TextButton(
            onPressed: onRetry,
            child: Text('Retry',
                style: AppTypography.labelMedium
                    .copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

// ── How it works card ──────────────────────────────────────────────────────────

class _HowItWorksCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const steps = [
      (
        icon: Icons.mic_rounded,
        text: 'Tap mic and speak in Telugu, Hindi or English — AI understands all'
      ),
      (
        icon: Icons.auto_awesome_rounded,
        text: 'Groq Whisper transcribes your voice, Groq AI analyses symptoms'
      ),
      (
        icon: Icons.grid_view_rounded,
        text: 'See condition, severity and first-aid tips'
      ),
      (
        icon: Icons.video_call_rounded,
        text: 'Connect directly with a doctor if needed'
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.ambient,
      ),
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
                      child:
                          Text(s.text, style: AppTypography.bodyMedium)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Small pill chip ────────────────────────────────────────────────────────────

class _SmallPill extends StatelessWidget {
  const _SmallPill(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          style: AppTypography.labelSmall
              .copyWith(color: AppColors.primary)),
    );
  }
}
