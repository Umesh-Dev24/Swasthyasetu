/// Example usage of GeminiService for telemedicine symptom analysis
///
/// This demonstrates how to use the multilingual Gemini AI service
/// in your SwasthyaSetu app for English, Hindi, and Telugu patients.
library;

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'gemini_service.dart';

// ─────────────────────────────────────────────────────────────────────────────

/// Example 1: English symptom analysis
Future<void> exampleEnglish() async {
  final service = GeminiService.instance;

  try {
    final result = await service.analyzeSymptoms(
      'I have a severe headache and high fever for 3 days. Also feeling nauseous.',
      language: Language.english,
    );

    debugPrint('═══ RESULT (English) ═══');
    debugPrint('Summary: ${result.summary}');
    debugPrint('Conditions: ${result.possibleConditions}');
    debugPrint('Severity: ${result.severity}');
    debugPrint('Urgency: ${result.urgency}');
    debugPrint('Recommendation: ${result.recommendation}');
    debugPrint('First Aid: ${result.firstAidTips}');
  } catch (e) {
    debugPrint('Error: $e');
  }
}

// ─────────────────────────────────────────────────────────────────────────────

/// Example 2: Hindi symptom analysis
Future<void> exampleHindi() async {
  final service = GeminiService.instance;

  try {
    final result = await service.analyzeSymptoms(
      'मेरे पेट में तेज दर्द है और मुझे उल्टी आ रही है। पिछले 24 घंटे से ऐसा हो रहा है।',
      language: Language.hindi,
    );

    debugPrint('═══ RESULT (हिंदी) ═══');
    debugPrint('सारांश: ${result.summary}');
    debugPrint('संभावित स्थितियां: ${result.possibleConditions}');
    debugPrint('गंभीरता: ${result.severity}');
    debugPrint('तात्कालिकता: ${result.urgency}');
  } catch (e) {
    debugPrint('Error: $e');
  }
}

// ─────────────────────────────────────────────────────────────────────────────

/// Example 3: Telugu symptom analysis
Future<void> exampleTelugu() async {
  final service = GeminiService.instance;

  try {
    final result = await service.analyzeSymptoms(
      'నాకు చేతి, కాళ్ళలో నొప్పి ఉంది. దీర్ఘకాలం నుండి ఈ సమస్య ఉంది.',
      language: Language.telugu,
    );

    debugPrint('═══ RESULT (తెలుగు) ═══');
    debugPrint('సారాంశం: ${result.summary}');
    debugPrint('సంభావ్య స్థితులు: ${result.possibleConditions}');
    debugPrint('అతి ఔచిత్యం: ${result.urgency}');
  } catch (e) {
    debugPrint('Error: $e');
  }
}

// ─────────────────────────────────────────────────────────────────────────────

/// Example 4: Auto-detect language from input
Future<void> exampleAutoDetect() async {
  final service = GeminiService.instance;

  // Mixed language input
  const symptoms = 'Severe chest pain and कठिनाई breathing';
  final detectedLang = GeminiService.detectLanguage(symptoms);

  debugPrint('Detected Language: $detectedLang');

  try {
    final result = await service.analyzeSymptoms(
      symptoms,
      language: detectedLang,
    );
    debugPrint('Analysis complete: ${result.summary}');
  } catch (e) {
    debugPrint('Error: $e');
  }
}

// ─────────────────────────────────────────────────────────────────────────────

/// Example 5: Full workflow with error handling
Future<void> exampleFullWorkflow(String userInput) async {
  final service = GeminiService.instance;

  debugPrint('Starting analysis for: $userInput');

  try {
    // Auto-detect language
    final language = GeminiService.detectLanguage(userInput);
    debugPrint('Language detected: $language');

    // Analyze symptoms
    final result = await service.analyzeSymptoms(
      userInput,
      language: language,
    );

    // Process result
    debugPrint('═══ TELEMEDICINE ANALYSIS ═══');
    debugPrint('Language: ${result.inputLanguage}');
    debugPrint('Timestamp: ${result.timestamp}');
    debugPrint('');
    debugPrint('🔍 Summary:\n${result.summary}');
    debugPrint('');
    debugPrint('⚠️ Severity: ${result.severity.toUpperCase()}');
    debugPrint('🚑 Urgency: ${result.urgency}');
    debugPrint('');
    debugPrint('💊 Possible Conditions:');
    for (final condition in result.possibleConditions) {
      debugPrint('  • $condition');
    }
    debugPrint('');
    debugPrint('✅ Recommendation:\n${result.recommendation}');
    debugPrint('');
    debugPrint('🏥 First Aid Tips:');
    for (final tip in result.firstAidTips) {
      debugPrint('  → $tip');
    }
    debugPrint('');
    debugPrint('⚖️ ${result.disclaimer}');
  } on TimeoutException {
    debugPrint('❌ Request timed out. Please try again.');
  } catch (e) {
    debugPrint('❌ Analysis failed: $e');
    rethrow;
  }
}

// ─────────────────────────────────────────────────────────────────────────────

/// Example: UI Integration Pattern
///
/// ```dart
/// class SymptomAnalysisWidget extends StatefulWidget {
///   @override
///   State<SymptomAnalysisWidget> createState() => _SymptomAnalysisWidgetState();
/// }
///
/// class _SymptomAnalysisWidgetState extends State<SymptomAnalysisWidget> {
///   final _controller = TextEditingController();
///   SymptomAnalysisResult? _result;
///   bool _loading = false;
///
///   @override
///   Widget build(BuildContext context) {
///     return Column(
///       children: [
///         TextField(
///           controller: _controller,
///           decoration: InputDecoration(hintText: 'Describe your symptoms...'),
///           maxLines: 4,
///         ),
///         SizedBox(height: 16),
///         ElevatedButton(
///           onPressed: _loading ? null : _analyze,
///           child: _loading ? CircularProgressIndicator() : Text('Analyze'),
///         ),
///         if (_result != null) ...[
///           SizedBox(height: 24),
///           _buildResultCard(_result!),
///         ]
///       ],
///     );
///   }
///
///   Future<void> _analyze() async {
///     setState(() => _loading = true);
///     try {
///       final language = GeminiService.detectLanguage(_controller.text);
///       _result = await GeminiService.instance.analyzeSymptoms(
///         _controller.text,
///         language: language,
///       );
///       setState(() {});
///     } catch (e) {
///       ScaffoldMessenger.of(context).showSnackBar(
///         SnackBar(content: Text('Error: $e')),
///       );
///     } finally {
///       setState(() => _loading = false);
///     }
///   }
///
///   Widget _buildResultCard(SymptomAnalysisResult result) {
///     return Card(
///       child: Padding(
///         padding: EdgeInsets.all(16),
///         child: Column(
///           crossAxisAlignment: CrossAxisAlignment.start,
///           children: [
///             Text('Severity: ${result.severity}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
///             SizedBox(height: 8),
///             Text(result.summary),
///             // ... more UI here
///           ],
///         ),
///       ),
///     );
///   }
/// }
/// ```
