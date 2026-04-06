import 'package:flutter_dotenv/flutter_dotenv.dart';

/// API keys loaded from .env at runtime.
/// Never hardcode real values here — this file is safe to commit.
abstract final class ApiKeys {
  static String get groq =>
      dotenv.env['GROQ_API_KEY'] ?? '';

  static String get agoraAppId =>
      dotenv.env['AGORA_APP_ID'] ?? '';

  static String get supabaseUrl =>
      dotenv.env['SUPABASE_URL'] ?? '';

  static String get supabaseAnonKey =>
      dotenv.env['SUPABASE_ANON_KEY'] ?? '';
}
