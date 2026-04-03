/// AiSymptomCheckerScreen — multilingual AI symptom analysis with voice input.
///
/// Supports: English (en_IN), हिंदी (hi_IN), తెలుగు (te_IN)
/// Voice: speech_to_text package
/// AI:    GeminiService → gemini-1.5-flash
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/gradient_button.dart';
import '../services/gemini_service.dart';

// ── Language config ────────────────────────────────────────────────────────────

class _LangConfig {
  const _LangConfig(
      {required this.code,
      required this.label,
      required this.localeId,
      required this.hint});
  final String code;
  final String label;
  final String localeId;
  final String hint;
}

const _languages = [
  _LangConfig(
    code: 'EN',
    label: 'English',
    localeId: 'en_IN',
    hint: 'e.g. I have fever and headache since 2 days...',
  ),
  _LangConfig(
    code: 'हिंदी',
    label: 'Hindi',
    localeId: 'hi_IN',
    hint: 'जैसे: मुझे 2 दिन से बुखार और सिरदर्द है...',
  ),
  _LangConfig(
    code: 'తెలుగు',
    label: 'Telugu',
    localeId: 'te_IN',
    hint: 'ఉదా: నాకు 2 రోజులుగా జ్వరం మరియు తలనొప్పి ఉంది...',
  ),
];

// ── Screen ─────────────────────────────────────────────────────────────────────

class AiSymptomCheckerScreen extends StatefulWidget {
  const AiSymptomCheckerScreen({super.key});

  @override
  State<AiSymptomCheckerScreen> createState() =>
      _AiSymptomCheckerScreenState();
}

class _AiSymptomCheckerScreenState extends State<AiSymptomCheckerScreen>
    with TickerProviderStateMixin {
  // ── Controllers ────────────────────────────────────────────────────────────
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  late AnimationController _micPulseCtrl;
  late Animation<double> _micPulse;

  // ── Speech ─────────────────────────────────────────────────────────────────
  final _speech = SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;

  // ── State ──────────────────────────────────────────────────────────────────
  int _langIndex = 0;
  bool _isLoading = false;
  SymptomAnalysisResult? _result;
  String? _errorMessage;

  _LangConfig get _lang => _languages[_langIndex];

  bool get _canAnalyse => _textController.text.trim().isNotEmpty;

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
    _initSpeech();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _micPulseCtrl.dispose();
    _speech.stop();
    super.dispose();
  }

  // ── Speech init ────────────────────────────────────────────────────────────
  Future<void> _initSpeech() async {
    // Android requires RECORD_AUDIO runtime permission BEFORE initialize()
    final micStatus = await Permission.microphone.request();
    debugPrint('[STT] microphone permission: $micStatus');

    if (micStatus != PermissionStatus.granted) {
      debugPrint('[STT] mic permission denied — voice disabled');
      if (mounted) setState(() => _speechAvailable = false);
      return;
    }

    _speechAvailable = await _speech.initialize(
      onStatus: (status) {
        debugPrint('[STT] status: $status');
        if (status == 'done' || status == 'notListening') {
          if (mounted) setState(() => _isListening = false);
        }
      },
      onError: (error) {
        debugPrint('[STT] error: $error');
        if (mounted) setState(() => _isListening = false);
      },
    );
    debugPrint('[STT] initialized: $_speechAvailable');
    if (mounted) setState(() {});
  }

  // ── Toggle mic ─────────────────────────────────────────────────────────────
  Future<void> _toggleMic() async {
    if (!_speechAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Speech recognition not available on this device'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    setState(() => _isListening = true);

    await _speech.listen(
      onResult: (result) {
        debugPrint('[STT] words: ${result.recognizedWords} final=${result.finalResult}');
        if (mounted) {
          setState(() {
            _textController.text = result.recognizedWords;
            _textController.selection = TextSelection.fromPosition(
              TextPosition(offset: _textController.text.length),
            );
          });
        }
      },
      localeId: _lang.localeId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 4),
      listenOptions: SpeechListenOptions(partialResults: true), // real-time words
    );
  }

  // ── Analyse ────────────────────────────────────────────────────────────────
  Future<void> _analyse() async {
    if (!_canAnalyse) return;

    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    }

    setState(() {
      _isLoading = true;
      _result = null;
      _errorMessage = null;
    });

    await Future.delayed(const Duration(milliseconds: 100));
    _scrollToBottom();

    try {
      final res = await GeminiService.instance
          .analyzeSymptoms(_textController.text.trim());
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
              'Analysis failed: ${e.toString().replaceAll('Exception: ', '')}. Check internet connection and try again.';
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
    setState(() {
      _textController.clear();
      _result = null;
      _errorMessage = null;
      _isListening = false;
    });
    _speech.stop();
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
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.onSurface),
          onPressed: () => Navigator.of(context).maybePop(),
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
          // ── Scrollable content ───────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Hero heading ──────────────────────────────────────────
                  _GradientHeading(),
                  const SizedBox(height: 6),
                  Text(
                    'Describe in English, हिंदी, or తెలుగు',
                    style: AppTypography.bodySmall
                        .copyWith(color: AppColors.secondary),
                  ),
                  const SizedBox(height: 24),

                  // ── Language selector ──────────────────────────────────────
                  Row(
                    children: List.generate(_languages.length, (i) {
                      final active = i == _langIndex;
                      return Padding(
                        padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                        child: GestureDetector(
                          onTap: () {
                            setState(() => _langIndex = i);
                            if (_isListening) {
                              _speech.stop();
                              setState(() => _isListening = false);
                            }
                          },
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
                                color:
                                    active ? AppColors.white : AppColors.onSurface,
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

                  // ── Input card with mic ────────────────────────────────────
                  _InputCard(
                    controller: _textController,
                    hint: _lang.hint,
                    isListening: _isListening,
                    speechAvailable: _speechAvailable,
                    micPulse: _micPulse,
                    onMicTap: _toggleMic,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),

                  // ── Analyse button ─────────────────────────────────────────
                  GradientButton(
                    label: _isLoading ? 'Analysing…' : 'Check Symptoms',
                    icon: _isLoading ? null : Icons.search_rounded,
                    isLoading: _isLoading,
                    onPressed:
                        _canAnalyse && !_isLoading ? _analyse : null,
                  ),

                  // ── Error ──────────────────────────────────────────────────
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    _ErrorBanner(message: _errorMessage!, onRetry: _analyse),
                  ],

                  // ── Loading shimmer ────────────────────────────────────────
                  if (_isLoading) ...[
                    const SizedBox(height: 28),
                    _LoadingBento(),
                  ],

                  // ── Bento results ──────────────────────────────────────────
                  if (_result != null) ...[
                    const SizedBox(height: 28),
                    _BentoResults(result: _result!),
                  ],

                  // ── How it works (idle state) ──────────────────────────────
                  if (!_isLoading && _result == null && _errorMessage == null) ...[
                    const SizedBox(height: 28),
                    _HowItWorksCard(),
                  ],
                ],
              ),
            ),
          ),

          // ── Sticky "Consult Doctor" CTA (shown after result) ─────────────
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
          shaderCallback: (bounds) =>
              AppGradients.primary.createShader(bounds),
          child: Text(
            'bothering you?',
            style: AppTypography.headlineMedium.copyWith(
              color: Colors.white, // overridden by shader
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
    required this.isListening,
    required this.speechAvailable,
    required this.micPulse,
    required this.onMicTap,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final bool isListening;
  final bool speechAvailable;
  final Animation<double> micPulse;
  final VoidCallback onMicTap;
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
          // Live indicator when listening
          if (isListening)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('Listening…',
                      style: AppTypography.labelSmall
                          .copyWith(color: AppColors.primary)),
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

          // Bottom row: char count + mic
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                controller.text.isEmpty
                    ? 'Speak or type your symptoms'
                    : '${controller.text.trim().split(' ').length} word${controller.text.trim().split(' ').length == 1 ? '' : 's'}',
                style: AppTypography.labelSmall
                    .copyWith(color: AppColors.secondary),
              ),
              // Mic button with animated glow
              AnimatedBuilder(
                animation: micPulse,
                builder: (context, _) {
                  return GestureDetector(
                    onTap: onMicTap,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient:
                            isListening ? AppGradients.primary : null,
                        color: isListening
                            ? null
                            : AppColors.surfaceContainer,
                        shape: BoxShape.circle,
                        boxShadow: isListening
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
                      child: Icon(
                        isListening
                            ? Icons.mic_rounded
                            : Icons.mic_none_rounded,
                        color: isListening
                            ? AppColors.white
                            : speechAvailable
                                ? AppColors.primary
                                : AppColors.secondary,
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
          // Skeleton cards
          _SkeletonCard(height: 80, opacity: _shimmer.value),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child:
                    _SkeletonCard(height: 100, opacity: _shimmer.value * 0.8)),
            const SizedBox(width: 10),
            Expanded(
                child:
                    _SkeletonCard(height: 100, opacity: _shimmer.value * 0.6)),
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
        'high' => AppColors.error.withAlpha(20),
        'moderate' => const Color(0xFFFFF8E1),
        _ => AppColors.tertiary.withAlpha(15),
      };

  Color get _severityColor => switch (result.severity) {
        'high' => AppColors.error,
        'moderate' => const Color(0xFFF59E0B),
        _ => AppColors.tertiary,
      };

  String get _severityLabel => switch (result.severity) {
        'high' => 'High — Urgent',
        'moderate' => 'Moderate',
        _ => 'Mild',
      };

  IconData get _severityIcon => switch (result.severity) {
        'high' => Icons.warning_rounded,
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
                  Text('Gemini AI',
                      style: AppTypography.labelSmall
                          .copyWith(color: Colors.white)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // ── Condition card (full width, left gradient bar) ────────────────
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
                // Left accent bar
                Container(
                  width: 5,
                  decoration: const BoxDecoration(
                    gradient: AppGradients.primary,
                  ),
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
                          style: AppTypography.bodySmall.copyWith(height: 1.5),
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

        // ── Severity + Action row ─────────────────────────────────────────
        Row(
          children: [
            // Severity card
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
            // Action card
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
                      result.severity == 'high'
                          ? 'Emergency Care'
                          : result.severity == 'moderate'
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

        // ── Recommendation card (full width) ──────────────────────────────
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
            ],
          ),
        ),
        const SizedBox(height: 10),

        // ── Disclaimer ────────────────────────────────────────────────────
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
          Expanded(
              child: Text(message, style: AppTypography.bodySmall)),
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

// ── How it works card ─────────────────────────────────────────────────────────

class _HowItWorksCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const steps = [
      (icon: Icons.mic_rounded, text: 'Speak or type your symptoms in your language'),
      (icon: Icons.auto_awesome_rounded, text: 'Gemini AI analyses your description'),
      (icon: Icons.grid_view_rounded, text: 'See condition, severity and next steps'),
      (icon: Icons.video_call_rounded, text: 'Connect directly with a doctor if needed'),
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
