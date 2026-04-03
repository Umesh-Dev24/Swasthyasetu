# GeminiService — Telemedicine AI Documentation

## Overview

The `GeminiService` is a production-ready AI assistant for SwasthyaSetu's telemedicine platform. It provides symptom analysis using Google's Gemini 2.0 Flash API with full support for English, Hindi (हिंदी), and Telugu (తెలుగు).

**Status:** ✅ Production-Ready | **Model:** Gemini 2.0 Flash | **Updated:** April 2026

---

## Key Features

### ✨ What's Included

- **Multilingual** — Supports English, Hindi, Telugu with auto-detection
- **Telemedicine-Focused** — Medical AI specifically trained for rural India context
- **Robust Error Handling** — Timeouts, JSON parsing, network failures
- **Rich Analysis** — 8+ fields including first-aid tips and urgency levels
- **Contextual Severity** — Maps to urgency (self-care, urgent-care, emergency)
- **Medical Disclaimers** — Auto-included to ensure compliance
- **Logging** — Detailed debug logs for troubleshooting

---

## Data Model

### `SymptomAnalysisResult`

```dart
class SymptomAnalysisResult {
  final String summary;                    // 2-3 sentence assessment
  final List<String> possibleConditions;   // Top 2-3 conditions
  final String severity;                   // low | moderate | high | critical
  final String urgency;                    // self-care | urgent-care | emergency
  final String recommendation;             // Next step for patient
  final List<String> firstAidTips;        // Immediate care instructions
  final String disclaimer;                 // Medical AI disclaimer
  final String inputLanguage;              // Language used for input
  final DateTime timestamp;                // When analysis was done
}
```

### Severity Levels

| Severity | Description | Examples |
|----------|-------------|----------|
| **low** | Self-care sufficient | Cold, minor aches, fatigue |
| **moderate** | Doctor needed within 24-48h | High fever (>101°F), persistent vomiting |
| **high** | Urgent care/ER within hours | Severe chest pain, difficulty breathing |
| **critical** | 🚨 **EMERGENCY** | Unconsciousness, severe trauma, acute poisoning |

### Urgency Mapping

- `low` severity → **self-care** (home remedies, rest)
- `moderate` severity → **urgent-care** (clinic visit within 24h)
- `high` or `critical` severity → **emergency** (call ambulance/9-1-1)

---

## Usage

### Basic Usage

```dart
import 'features/services/gemini_service.dart';

// Initialize (singleton)
final service = GeminiService.instance;

// Analyze symptoms in English
final result = await service.analyzeSymptoms(
  'I have a severe headache and high fever',
  language: Language.english,
);

print(result.summary);
print(result.possibleConditions); // ['Malaria', 'Dengue', 'Infection']
print(result.urgency);             // 'urgent-care'
```

### Hindi Input

```dart
final result = await service.analyzeSymptoms(
  'मेरे पेट में तेज दर्द है और उल्टी आ रही है।',
  language: Language.hindi,
);

print(result.summary); // In English
```

### Telugu Input

```dart
final result = await service.analyzeSymptoms(
  'నాకు ఉక్కెక్క ఉంది మరియు శ్వాస తీసుకోవటం కష్టం',
  language: Language.telugu,
);
```

### Auto-Detect Language

```dart
// Automatically detects the language
final language = GeminiService.detectLanguage('मेरे सिर में दर्द है');
// Returns: Language.hindi

final result = await service.analyzeSymptoms(
  'મને ને તાવ વધ્યો છે',
  language: language, // Auto-detected
);
```

---

## API Details

### `analyzeSymptoms(String symptoms, {Language language})`

**Parameters:**
- `symptoms` — Patient's symptom description (can be multi-line)
- `language` — Language enum (default: English)

**Returns:** `Future<SymptomAnalysisResult>`

**Throws:**
- `TimeoutException` — If API takes >30s
- `FormatException` — If JSON response is malformed
- `Exception` — For network/API errors

**Example:**
```dart
try {
  final result = await service.analyzeSymptoms(
    'Severe cough and fever for 5 days',
    language: Language.english,
  );
  // Handle result
} on TimeoutException {
  // Show "Please try again" message
} catch (e) {
  // Log error and show generic message
}
```

---

## Language Support

### Supported Languages

| Language | Code | Example |
|----------|------|---------|
| **English** | `en` | "I have a headache" |
| **Hindi** | `hi` | "मेरे सिर में दर्द है" |
| **Telugu** | `te` | "నాకు తల నొప్పి ఉంది" |

### Auto-Detection

The service auto-detects language using Unicode character ranges:

```dart
// Hindi detection (U+0900–U+097F)
// Telugu detection (U+0C00–U+0C7F)
// Falls back to English if no Unicode matches

final lang = GeminiService.detectLanguage(input);
```

**Detection is accurate for:**
- Pure language inputs (all Hindi or all Telugu)
- Mixed scripts with dominant language

**May need explicit specification for:**
- Single-word inputs
- Mixed code-switched text

---

## Error Handling

### Timeout (>30 seconds)

```dart
try {
  final result = await service.analyzeSymptoms(symptoms);
} on TimeoutException catch (e) {
  print('Request timed out. Please try again.');
  // Retry or show user message
}
```

### JSON Parse Error

```dart
try {
  final result = await service.analyzeSymptoms(symptoms);
} on FormatException catch (e) {
  print('Failed to parse AI response');
  // Log error, show generic message
}
```

### Network Error

```dart
try {
  final result = await service.analyzeSymptoms(symptoms);
} catch (e) {
  print('Network error: $e');
  // Show offline message or retry
}
```

---

## Logging

The service provides detailed logs for debugging:

```
[Gemini] analyzeSymptoms — language: हिंदी, input: मेरे पेट में दर्द है...
[Gemini] Raw response received: {"summary": "Patient reports...}...
```

**Enable logging:**
```dart
// Logs are automatically printed via debugPrint()
// In debug builds, use Flutter DevTools to view logs
```

---

## Configuration

### Required Setup

1. **API Key** — Add to `lib/core/constants/api_keys.dart`:
   ```dart
   class ApiKeys {
     static const String gemini = 'YOUR_GEMINI_API_KEY';
   }
   ```

2. **Dependency** — Already included in `pubspec.yaml`:
   ```yaml
   dependencies:
     google_generative_ai: ^latest
   ```

### Optional Tuning

Model parameters can be adjusted in `_getModel()`:

```dart
GenerationConfig(
  temperature: 0.3,        // Lower = more consistent, Higher = more creative
  topP: 0.8,              // Nucleus sampling
  topK: 40,               // Top-K sampling
  maxOutputTokens: 1024,  // Max response length
)
```

---

## Response Example

### Request
```dart
await GeminiService.instance.analyzeSymptoms(
  'High fever (103F), cough, body aches for 2 days',
  language: Language.english,
);
```

### Response
```
SymptomAnalysisResult(
  summary: Patient reports fever of 103°F with persistent cough and body aches for 2 days. 
            These symptoms suggest a respiratory infection or viral illness. 
            Urgent medical evaluation is recommended.
  possibleConditions: ['Influenza', 'COVID-19', 'Bronchitis']
  severity: high
  urgency: urgent-care
  recommendation: Visit a doctor or urgent care clinic within 4-6 hours for proper diagnosis.
  firstAidTips: [
    'Rest in a cool, well-ventilated room',
    'Drink plenty of water and warm fluids',
    'Use paracetamol (500mg) every 6 hours for fever',
    'Monitor oxygen levels if available'
  ]
  disclaimer: This AI assessment is for informational purposes only...
  inputLanguage: English
  timestamp: 2026-04-15 14:30:22.123456
)
```

---

## Best Practices

### ✅ Do

- ✓ Use auto-detection for best UX
- ✓ Handle timeouts gracefully (retry with exponential backoff)
- ✓ Show disclaimers prominently to users
- ✓ Log all analyses for medical records
- ✓ Collect user feedback on accuracy
- ✓ Validate API key at app startup

### ❌ Don't

- ✗ Never show AI response as medical diagnosis
- ✗ Don't cache results (always fresh analysis)
- ✗ Don't silently fail on errors (inform user)
- ✗ Don't use for critical/emergency decisions alone
- ✗ Don't expose API key in frontend code

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| **Empty response** | Check API key, rate limits, Gemini API status |
| **Timeout** | Increase timeout or retry later |
| **JSON parse error** | Check logs, report to team |
| **Wrong language detected** | Use explicit language parameter |
| **API key error** | Verify key in `api_keys.dart` |

---

## Testing

```dart
// Unit test example
test('analyzeSymptoms returns result', () async {
  final service = GeminiService.instance;
  final result = await service.analyzeSymptoms(
    'fever',
    language: Language.english,
  );
  
  expect(result.summary, isNotEmpty);
  expect(result.possibleConditions, isNotEmpty);
  expect(['low', 'moderate', 'high', 'critical'], contains(result.severity));
  expect(['self-care', 'urgent-care', 'emergency'], contains(result.urgency));
});
```

---

## Support

For issues or questions:
1. Check logs in Flutter DevTools
2. Verify API key and quota
3. Test with simple symptom descriptions first
4. Check Gemini API status page
5. Review error messages carefully

---

**Last Updated:** April 15, 2026 | **Version:** 2.0 Production
