/// GeminiService — Telemedicine AI for SwasthyaSetu
/// ✓ Production-ready Gemini 2.0 Flash integration
/// ✓ Multilingual: English, हिंदी, తెలుగు
/// ✓ Robust error handling & JSON parsing
library;

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../core/constants/api_keys.dart';

// ── Enums ─────────────────────────────────────────────────────────────────────

enum Language { english, hindi, telugu }

// ── Result Models ─────────────────────────────────────────────────────────────

class SymptomAnalysisResult {
  const SymptomAnalysisResult({
    required this.summary,
    required this.possibleConditions,
    required this.severity,
    required this.urgency,
    required this.recommendation,
    required this.firstAidTips,
    required this.disclaimer,
    required this.inputLanguage,
    required this.timestamp,
  });

  final String summary;
  final List<String> possibleConditions;
  final String severity; // 'low' | 'moderate' | 'high' | 'critical'
  final String urgency; // 'self-care' | 'urgent-care' | 'emergency'
  final String recommendation;
  final List<String> firstAidTips;
  final String disclaimer;
  final String inputLanguage;
  final DateTime timestamp;

  factory SymptomAnalysisResult.fromJson(Map<String, dynamic> json,
      {String language = 'English'}) {
    return SymptomAnalysisResult(
      summary: json['summary'] as String? ?? 'Unable to analyze symptoms',
      possibleConditions:
          List<String>.from(json['possibleConditions'] as List? ?? []),
      severity: json['severity'] as String? ?? 'moderate',
      urgency: json['urgency'] as String? ?? 'urgent-care',
      recommendation: json['recommendation'] as String? ??
          'Please consult a healthcare professional',
      firstAidTips: List<String>.from(json['firstAidTips'] as List? ?? []),
      disclaimer: json['disclaimer'] as String? ?? _defaultDisclaimer(),
      inputLanguage: language,
      timestamp: DateTime.now(),
    );
  }

  static String _defaultDisclaimer() =>
      'This AI assessment is for informational purposes only. '
      'It is not a substitute for professional medical advice, diagnosis, or treatment. '
      'Always consult a qualified healthcare provider for medical concerns.';

  @override
  String toString() => 'SymptomAnalysisResult('
      'summary: $summary, '
      'conditions: $possibleConditions, '
      'severity: $severity, '
      'urgency: $urgency)';
}

// ── Main Service ──────────────────────────────────────────────────────────────

class GeminiService {
  GeminiService._();
  static final GeminiService instance = GeminiService._();

  GenerativeModel? _model;
  final Duration _timeout = const Duration(seconds: 30);

  GenerativeModel _getModel() {
    _model ??= GenerativeModel(
      model: 'gemini-2.0-flash', // Latest stable model
      apiKey: ApiKeys.gemini,
      generationConfig: GenerationConfig(
        temperature: 0.3, // Lower temp for medical consistency
        topP: 0.8,
        topK: 40,
        responseMimeType: 'application/json',
        maxOutputTokens: 1024,
      ),
      systemInstruction: Content.text(
          'You are a compassionate medical AI assistant for SwasthyaSetu—a telemedicine platform serving rural India. '
          'Provide clear, evidence-based guidance in the user\'s language. Always prioritize safety with appropriate disclaimers. '
          'Return ONLY valid JSON, no markdown or extra text.'),
    );
    return _model!;
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Analyze symptoms in patient's preferred language
  Future<SymptomAnalysisResult> analyzeSymptoms(
    String symptoms, {
    Language language = Language.english,
  }) async {
    final langName = _languageName(language);
    final symptomsPreview =
        symptoms.length > 50 ? symptoms.substring(0, 50) : symptoms;
    debugPrint(
        '[Gemini] analyzeSymptoms — language: $langName, input: $symptomsPreview...');

    try {
      final prompt = _buildPrompt(symptoms, language);
      final content = [Content.text(prompt)];

      final response = await _getModel()
          .generateContent(content)
          .timeout(_timeout, onTimeout: () {
        throw TimeoutException(
            'Gemini API timeout after ${_timeout.inSeconds}s');
      });

      final raw = response.text ?? '';

      if (raw.isEmpty) {
        throw Exception('Empty response from Gemini API');
      }

      final rawPreview = raw.length > 100 ? raw.substring(0, 100) : raw;
      debugPrint('[Gemini] Raw response received: $rawPreview...');

      return _parseResponse(raw, language: langName);
    } on TimeoutException catch (e) {
      debugPrint('[Gemini] TIMEOUT: $e');
      rethrow;
    } catch (e, st) {
      debugPrint('[Gemini] ERROR: $e\nStackTrace: $st');
      rethrow;
    }
  }

  // ── Prompt Builder ────────────────────────────────────────────────────────────

  String _buildPrompt(String symptoms, Language language) {
    final langCode = _languageCode(language);

    return '''
You are a medical AI for a telemedicine platform. Analyze these symptoms and return ONLY a valid JSON response.

Patient symptoms (in $langCode): $symptoms

RETURN ONLY THIS JSON STRUCTURE (no markdown, no explanation):
{
  "summary": "2-3 sentence medical assessment in English",
  "possibleConditions": ["Condition 1", "Condition 2", "Condition 3"],
  "severity": "low|moderate|high|critical",
  "urgency": "self-care|urgent-care|emergency",
  "recommendation": "Clear next step for the patient",
  "firstAidTips": ["Tip 1", "Tip 2", "Tip 3"],
  "disclaimer": "Medical AI assessment only. Consult a doctor."
}

SEVERITY RULES:
- low: Minor symptoms, self-care sufficient (common cold, minor aches)
- moderate: Medical attention needed within 24-48h (high fever, persistent vomiting)
- high: Urgent care needed (severe chest pain, difficulty breathing, persistent bleeding)
- critical: EMERGENCY (unconsciousness, severe trauma, acute poisoning)

URGENCY MAPPING:
- self-care → low severity only
- urgent-care → moderate or high severity
- emergency → critical or high severity with life threat

Return ONLY the JSON. No markdown code blocks, no explanations.
''';
  }

  // ── JSON Parser ───────────────────────────────────────────────────────────

  SymptomAnalysisResult _parseResponse(String raw, {required String language}) {
    String cleaned = raw.trim();

    // Remove markdown backticks
    if (cleaned.startsWith('```json')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```json'), '')
          .replaceAll(RegExp(r'```$'), '')
          .trim();
    } else if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```'), '')
          .replaceAll(RegExp(r'```$'), '')
          .trim();
    }

    // Extract JSON if wrapped in other text
    final jsonMatch = RegExp(r'\{[^{}]*(?:\{[^{}]*\}[^{}]*)*\}', dotAll: true)
        .firstMatch(cleaned);
    if (jsonMatch != null) {
      cleaned = jsonMatch.group(0) ?? cleaned;
    }

    try {
      final parsed = jsonDecode(cleaned) as Map<String, dynamic>;
      return SymptomAnalysisResult.fromJson(parsed, language: language);
    } on FormatException catch (e) {
      debugPrint('[Gemini] JSON parse error: $e\nRaw: $cleaned');
      _logParsingError(cleaned, e);
      rethrow;
    }
  }

  void _logParsingError(String raw, FormatException error) {
    debugPrint('[Gemini Parse Error]');
    debugPrint('Error: $error');
    final preview = raw.length > 500 ? raw.substring(0, 500) : raw;
    debugPrint('Raw response (first 500 chars): $preview');
  }

  // ── Language Utilities ────────────────────────────────────────────────────────

  String _languageName(Language lang) {
    switch (lang) {
      case Language.english:
        return 'English';
      case Language.hindi:
        return 'हिंदी';
      case Language.telugu:
        return 'తెలుగు';
    }
  }

  String _languageCode(Language lang) {
    switch (lang) {
      case Language.english:
        return 'en';
      case Language.hindi:
        return 'hi';
      case Language.telugu:
        return 'te';
    }
  }

  // ── Language Detection ────────────────────────────────────────────────────────

  /// Auto-detect language from user input
  static Language detectLanguage(String text) {
    // Telugu detection (unique characters)
    if (RegExp(r'[\u0C00-\u0C7F]').hasMatch(text)) {
      return Language.telugu;
    }
    // Hindi detection
    if (RegExp(r'[\u0900-\u097F]').hasMatch(text)) {
      return Language.hindi;
    }
    // Default to English
    return Language.english;
  }
}
