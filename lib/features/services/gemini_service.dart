/// AiService — Groq LLaMA 3 REST integration.
///
/// Uses dart:io HttpClient — zero extra packages.
/// Groq API is OpenAI-compatible and free at https://console.groq.com
/// Supports multilingual: English, हिंदी, తెలుగు.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../core/constants/api_keys.dart';

// ── Prescription extraction result ───────────────────────────────────────────

class ExtractedMedicineItem {
  const ExtractedMedicineItem({
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.timing,
    required this.instruction,
  });

  final String name;
  final String dosage;
  final String frequency;
  final String timing;
  final String instruction;

  factory ExtractedMedicineItem.fromJson(Map<String, dynamic> j) {
    return ExtractedMedicineItem(
      name: (j['name'] as String?) ?? 'Unknown Medicine',
      dosage: (j['dosage'] as String?) ?? '1 dose',
      frequency: (j['frequency'] as String?) ?? 'Once daily',
      timing: (j['timing'] as String?) ?? 'Morning',
      instruction: (j['instruction'] as String?) ?? '',
    );
  }
}

class PrescriptionExtractionResult {
  const PrescriptionExtractionResult({
    required this.doctorName,
    required this.date,
    required this.diagnosis,
    required this.notes,
    required this.medicines,
  });

  final String doctorName;
  final String date;
  final String diagnosis;
  final String notes;
  final List<ExtractedMedicineItem> medicines;

  factory PrescriptionExtractionResult.fromJson(Map<String, dynamic> j) {
    final rawMeds = j['medicines'] as List<dynamic>? ?? [];
    return PrescriptionExtractionResult(
      doctorName: (j['doctorName'] as String?) ?? '',
      date: (j['date'] as String?) ?? '',
      diagnosis: (j['diagnosis'] as String?) ?? '',
      notes: (j['notes'] as String?) ?? '',
      medicines: rawMeds
          .whereType<Map<String, dynamic>>()
          .map(ExtractedMedicineItem.fromJson)
          .toList(),
    );
  }

  /// Fallback when OCR fails — empty result with a flag.
  static const empty = PrescriptionExtractionResult(
    doctorName: '',
    date: '',
    diagnosis: '',
    notes: '',
    medicines: [],
  );
}

// ── Language enum ─────────────────────────────────────────────────────────────

enum Language { english, hindi, telugu }

// ── Result model ──────────────────────────────────────────────────────────────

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
  final String severity;   // 'low' | 'moderate' | 'high' | 'critical'
  final String urgency;    // 'self-care' | 'urgent-care' | 'emergency'
  final String recommendation;
  final List<String> firstAidTips;
  final String disclaimer;
  final String inputLanguage;
  final DateTime timestamp;

  factory SymptomAnalysisResult.fromJson(
    Map<String, dynamic> json, {
    String language = 'English',
  }) {
    return SymptomAnalysisResult(
      summary: (json['summary'] as String?)?.trim() ?? 'Unable to analyze symptoms.',
      possibleConditions:
          List<String>.from((json['possibleConditions'] as List?) ?? []),
      severity: _validateSeverity(json['severity'] as String?),
      urgency: _validateUrgency(json['urgency'] as String?),
      recommendation: (json['recommendation'] as String?)?.trim() ??
          'Please consult a healthcare professional.',
      firstAidTips: List<String>.from((json['firstAidTips'] as List?) ?? []),
      disclaimer: (json['disclaimer'] as String?)?.trim() ??
          'This AI assessment is for informational purposes only. '
          'Always consult a qualified healthcare provider.',
      inputLanguage: language,
      timestamp: DateTime.now(),
    );
  }

  static String _validateSeverity(String? s) {
    final lower = (s ?? '').toLowerCase();
    if (lower == 'low') return 'low';
    if (lower == 'moderate') return 'moderate';
    if (lower == 'high') return 'high';
    if (lower == 'critical') return 'critical';
    if (lower.contains('crit')) return 'critical';
    if (lower.contains('high') || lower.contains('sever')) return 'high';
    if (lower.contains('mod') || lower.contains('med')) return 'moderate';
    return 'low';
  }

  static String _validateUrgency(String? s) {
    final lower = (s ?? '').toLowerCase().replaceAll(' ', '-');
    if (lower == 'self-care') return 'self-care';
    if (lower == 'urgent-care') return 'urgent-care';
    if (lower == 'emergency') return 'emergency';
    if (lower.contains('emerg')) return 'emergency';
    if (lower.contains('urgent')) return 'urgent-care';
    return 'self-care';
  }
}

// ── Service ───────────────────────────────────────────────────────────────────

/// Keep class name GeminiService so the rest of the codebase compiles as-is.
class GeminiService {
  GeminiService._();
  static final GeminiService instance = GeminiService._();

  // Groq API — OpenAI-compatible, free tier is very generous
  static const _groqHost = 'api.groq.com';
  static const _groqPath = '/openai/v1/chat/completions';

  // Models in priority order — first one that succeeds wins
  static const _models = [
    'llama-3.3-70b-versatile',    // best quality
    'llama-3.1-8b-instant',       // fastest fallback
  ];

  // ── Public API ─────────────────────────────────────────────────────────────

  Future<SymptomAnalysisResult> analyzeSymptoms(
    String symptoms, {
    Language language = Language.english,
  }) async {
    debugPrint('[Groq] analyze — lang=${_langName(language)}, input=$symptoms');

    if (ApiKeys.groq == 'YOUR_GROQ_API_KEY_HERE' || ApiKeys.groq.isEmpty) {
      throw Exception(
        'Groq API key not set.\n\n'
        'Go to console.groq.com → Create API Key\n'
        'Then paste it in lib/core/constants/api_keys.dart',
      );
    }

    Exception? lastError;
    for (final model in _models) {
      try {
        final result = await _callGroq(
          model: model,
          symptoms: symptoms,
          language: language,
        );
        debugPrint('[Groq] ✓ success with $model');
        return result;
      } on TimeoutException {
        debugPrint('[Groq] ✗ $model timeout');
        lastError = Exception('Request timed out. Check your internet connection.');
      } catch (e) {
        debugPrint('[Groq] ✗ $model error: $e');
        lastError = e is Exception ? e : Exception(e.toString());
      }
    }
    throw lastError ?? Exception('Groq API failed. Check your API key.');
  }

  // ── REST call ──────────────────────────────────────────────────────────────

  Future<SymptomAnalysisResult> _callGroq({
    required String model,
    required String symptoms,
    required Language language,
  }) async {
    final uri = Uri.https(_groqHost, _groqPath);

    final body = jsonEncode({
      'model': model,
      'messages': [
        {
          'role': 'system',
          'content':
              'You are a medical assistant AI for SwasthyaSetu, a telemedicine app for rural India. '
              'Always respond with ONLY a valid JSON object. No markdown, no explanation, no code fences.',
        },
        {
          'role': 'user',
          'content': _buildPrompt(symptoms, language),
        },
      ],
      'temperature': 0.2,
      'max_tokens': 800,
      'stream': false,
    });

    debugPrint('[Groq] POST → $model');

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final req = await client.postUrl(uri).timeout(const Duration(seconds: 20));
      req.headers.contentType = ContentType.json;
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${ApiKeys.groq}');
      req.write(body);

      final res = await req.close().timeout(const Duration(seconds: 20));
      final responseBody = await res.transform(utf8.decoder).join();

      debugPrint('[Groq] HTTP ${res.statusCode} — ${responseBody.length} chars');

      if (res.statusCode == 401) {
        throw Exception('Invalid Groq API key. Go to console.groq.com and create a new key.');
      }
      if (res.statusCode == 429) {
        throw Exception('Groq rate limit reached. Please wait a moment and try again.');
      }
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}: $responseBody');
      }

      return _parseGroqResponse(responseBody, language: language);
    } finally {
      client.close(force: false);
    }
  }

  // ── Prompt ─────────────────────────────────────────────────────────────────

  String _buildPrompt(String symptoms, Language language) {
    final langName = _langName(language);
    return '''
The patient described their symptoms in $langName. Understand the input regardless of language.

Respond with ONLY this JSON object (no markdown, no text before or after):
{
  "summary": "2-3 sentence plain English medical assessment of the symptoms",
  "possibleConditions": ["Most likely condition", "Second possibility", "Third possibility"],
  "severity": "low",
  "urgency": "self-care",
  "recommendation": "Clear actionable next step the patient should take right now",
  "firstAidTips": ["Practical tip 1", "Practical tip 2", "Practical tip 3"],
  "disclaimer": "This is AI-generated guidance only. Please consult a qualified doctor."
}

Severity must be exactly one of: "low" | "moderate" | "high" | "critical"
- low      → home care fine (mild cold, minor headache, fatigue)
- moderate → see a doctor within 24h (fever >2 days, vomiting, body pain)
- high     → urgent care needed now (chest pain, difficulty breathing, severe pain)
- critical → emergency/call ambulance (unconscious, heart attack signs, severe bleeding)

Urgency must be exactly one of: "self-care" | "urgent-care" | "emergency"

Patient symptoms: $symptoms''';
  }

  // ── Parse Groq response ────────────────────────────────────────────────────

  SymptomAnalysisResult _parseGroqResponse(
    String responseBody, {
    required Language language,
  }) {
    final apiJson = jsonDecode(responseBody) as Map<String, dynamic>;

    final choices = apiJson['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('No choices in Groq response');
    }

    final message =
        (choices[0] as Map<String, dynamic>)['message'] as Map<String, dynamic>?;
    final text = (message?['content'] as String?)?.trim();

    if (text == null || text.isEmpty) {
      throw Exception('Empty content from Groq');
    }

    debugPrint('[Groq] raw text: $text');
    return _parseSymptomJson(text, language: language);
  }

  // ── Parse inner symptom JSON from LLM output ──────────────────────────────

  SymptomAnalysisResult _parseSymptomJson(
    String raw, {
    required Language language,
  }) {
    String s = raw.trim();

    // Strip markdown fences the model sometimes adds despite instructions
    s = s
        .replaceAll(RegExp(r'```json\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'```\s*'), '')
        .trim();

    // Extract the outermost { ... } block
    final start = s.indexOf('{');
    final end = s.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      throw FormatException('No JSON object found in response: $s');
    }
    s = s.substring(start, end + 1);

    debugPrint('[Groq] parsing JSON: $s');

    final json = jsonDecode(s) as Map<String, dynamic>;
    return SymptomAnalysisResult.fromJson(json, language: _langName(language));
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _langName(Language lang) => switch (lang) {
        Language.english => 'English',
        Language.hindi => 'हिंदी',
        Language.telugu => 'తెలుగు',
      };

  // ── Speech-to-text via Groq Whisper ───────────────────────────────────────

  static const _whisperPath = '/openai/v1/audio/transcriptions';

  /// Transcribes [audioBytes] (m4a/mp4) using Groq Whisper.
  ///
  /// Language is **auto-detected** — works for Telugu, Hindi, English and 97+
  /// other languages without any device language packs.
  /// Returns the transcribed text, or throws on failure.
  Future<String> transcribeAudio(List<int> audioBytes) async {
    if (ApiKeys.groq == 'YOUR_GROQ_API_KEY_HERE' || ApiKeys.groq.isEmpty) {
      throw Exception('Groq API key not set.');
    }

    final boundary = 'whisper${DateTime.now().millisecondsSinceEpoch}';
    final uri = Uri.https(_groqHost, _whisperPath);

    // Build multipart/form-data body manually (no extra packages needed)
    final body = <int>[];

    void addField(String name, String value) {
      body.addAll(utf8.encode('--$boundary\r\n'));
      body.addAll(
          utf8.encode('Content-Disposition: form-data; name="$name"\r\n\r\n'));
      body.addAll(utf8.encode('$value\r\n'));
    }

    addField('model', 'whisper-large-v3-turbo'); // fast + accurate, free tier
    addField('response_format', 'json');
    // No 'language' field → Whisper auto-detects Telugu/Hindi/English

    // Audio file part
    body.addAll(utf8.encode('--$boundary\r\n'));
    body.addAll(utf8.encode(
        'Content-Disposition: form-data; name="file"; filename="audio.m4a"\r\n'));
    body.addAll(utf8.encode('Content-Type: audio/mp4\r\n\r\n'));
    body.addAll(audioBytes);
    body.addAll(utf8.encode('\r\n'));
    body.addAll(utf8.encode('--$boundary--\r\n'));

    debugPrint('[Whisper] sending ${audioBytes.length} bytes to Groq');

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);

    try {
      final req =
          await client.postUrl(uri).timeout(const Duration(seconds: 40));
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${ApiKeys.groq}');
      req.headers
          .set('Content-Type', 'multipart/form-data; boundary=$boundary');
      req.contentLength = body.length;
      req.add(body);

      final res = await req.close().timeout(const Duration(seconds: 40));
      final responseText = await res.transform(utf8.decoder).join();
      debugPrint('[Whisper] HTTP ${res.statusCode} — ${responseText.length} chars');

      if (res.statusCode == 400) {
        throw Exception(
            'Audio format not supported. Try speaking for at least 1 second.');
      }
      if (res.statusCode != 200) {
        throw Exception('Whisper HTTP ${res.statusCode}: $responseText');
      }

      final json = jsonDecode(responseText) as Map<String, dynamic>;
      final text = (json['text'] as String? ?? '').trim();
      debugPrint('[Whisper] transcribed: $text');
      return text;
    } finally {
      client.close(force: false);
    }
  }

  // ── Prescription OCR via Groq vision ──────────────────────────────────────

  static const _visionModels = [
    'meta-llama/llama-4-scout-17b-16e-instruct',
    'llama-3.2-11b-vision-preview',
  ];

  /// Sends [imageBytes] (JPEG) to a Groq vision model and extracts structured
  /// prescription data.  Returns [PrescriptionExtractionResult.empty] on any
  /// failure so the caller can degrade gracefully.
  Future<PrescriptionExtractionResult> extractPrescription(
      Uint8List imageBytes) async {
    if (ApiKeys.groq == 'YOUR_GROQ_API_KEY_HERE' || ApiKeys.groq.isEmpty) {
      debugPrint('[Groq] API key not set — skipping OCR');
      return PrescriptionExtractionResult.empty;
    }

    final base64Image = base64Encode(imageBytes);
    const prompt = '''
You are a medical prescription reader. Analyse the prescription image and respond ONLY with a valid JSON object — no markdown, no extra text.

{
  "doctorName": "Full name including Dr. prefix or empty string",
  "date": "Date on prescription as written, e.g. 15 Apr 2025",
  "diagnosis": "Diagnosis or chief complaint written on prescription",
  "notes": "Any follow-up or special instructions from doctor",
  "medicines": [
    {
      "name": "Medicine name with strength e.g. Metformin 500mg",
      "dosage": "Strength e.g. 500mg",
      "frequency": "Once daily | Twice daily | Thrice daily | etc.",
      "timing": "Morning | After meals | At night | etc.",
      "instruction": "Full instruction as written e.g. 1 tablet twice daily after meals"
    }
  ]
}

If a field cannot be read from the image, use an empty string for strings or an empty array for medicines.''';

    Exception? lastError;
    for (final model in _visionModels) {
      try {
        final result = await _callGroqVision(
          model: model,
          base64Image: base64Image,
          prompt: prompt,
        );
        debugPrint('[Groq] ✓ vision OCR success with $model');
        return result;
      } on TimeoutException {
        debugPrint('[Groq] ✗ vision $model timeout');
        lastError = Exception('Vision request timed out.');
      } catch (e) {
        debugPrint('[Groq] ✗ vision $model error: $e');
        lastError = e is Exception ? e : Exception(e.toString());
      }
    }
    debugPrint('[Groq] OCR failed: $lastError — returning empty result');
    return PrescriptionExtractionResult.empty;
  }

  Future<PrescriptionExtractionResult> _callGroqVision({
    required String model,
    required String base64Image,
    required String prompt,
  }) async {
    final uri = Uri.https(_groqHost, _groqPath);

    final body = jsonEncode({
      'model': model,
      'messages': [
        {
          'role': 'user',
          'content': [
            {
              'type': 'image_url',
              'image_url': {
                'url': 'data:image/jpeg;base64,$base64Image',
              },
            },
            {
              'type': 'text',
              'text': prompt,
            },
          ],
        },
      ],
      'temperature': 0.1,
      'max_tokens': 1024,
      'stream': false,
    });

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);

    try {
      final req =
          await client.postUrl(uri).timeout(const Duration(seconds: 30));
      req.headers.contentType = ContentType.json;
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${ApiKeys.groq}');
      req.write(body);

      final res = await req.close().timeout(const Duration(seconds: 30));
      final responseBody = await res.transform(utf8.decoder).join();
      debugPrint('[Groq] vision HTTP ${res.statusCode} — ${responseBody.length} chars');

      if (res.statusCode == 400) {
        // Model may not support vision — bubble up so we try next model
        throw Exception('Model $model does not support vision (HTTP 400)');
      }
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}: $responseBody');
      }

      return _parseVisionResponse(responseBody);
    } finally {
      client.close(force: false);
    }
  }

  PrescriptionExtractionResult _parseVisionResponse(String responseBody) {
    final apiJson = jsonDecode(responseBody) as Map<String, dynamic>;
    final choices = apiJson['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('No choices in Groq vision response');
    }
    final message =
        (choices[0] as Map<String, dynamic>)['message'] as Map<String, dynamic>?;
    String text = ((message?['content'] as String?) ?? '').trim();

    // Strip markdown fences
    text = text
        .replaceAll(RegExp(r'```json\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'```\s*'), '')
        .trim();

    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) {
      throw FormatException('No JSON object in vision response: $text');
    }
    text = text.substring(start, end + 1);
    debugPrint('[Groq] vision JSON: $text');

    final json = jsonDecode(text) as Map<String, dynamic>;
    return PrescriptionExtractionResult.fromJson(json);
  }

  // ── Language auto-detection ───────────────────────────────────────────────

  static Language detectLanguage(String text) {
    if (RegExp(r'[\u0C00-\u0C7F]').hasMatch(text)) return Language.telugu;
    if (RegExp(r'[\u0900-\u097F]').hasMatch(text)) return Language.hindi;
    return Language.english;
  }
}
