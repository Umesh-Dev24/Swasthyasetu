import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/splash/splash_screen.dart';
import '../../features/onboarding/onboarding_screen_1.dart';
import '../../features/onboarding/onboarding_screen_2.dart';
import '../../features/onboarding/onboarding_screen_3.dart';
import '../../features/auth/language_selection_screen.dart';
import '../../features/auth/welcome_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/emergency/emergency_screen.dart';
import '../../features/ai/ai_chatbot_screen.dart';
import '../../features/ai/ai_symptom_checker_screen.dart';
import '../../features/records/health_records_screen.dart';
import '../../features/records/prescription_upload_screen.dart';
import '../../features/medicine/medicine_tracker_screen.dart';
import '../../features/medicine/medicine_availability_screen.dart';
import '../../features/health/health_monitoring_screen.dart';
import '../../features/health/video_consultation_screen.dart';
import '../../features/health/video_call_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/doctor/doctor_model.dart';

/// Named route path constants.
abstract final class AppRoutes {
  // ── Auth ──────────────────────────────────────────────────────────────────
  static const splash = '/splash';
  static const onboarding1 = '/onboarding/1';
  static const onboarding2 = '/onboarding/2';
  static const onboarding3 = '/onboarding/3';
  static const language = '/language';
  static const welcome = '/welcome';
  static const login = '/login';

  // ── Root tabs (context.go) ────────────────────────────────────────────────
  static const home = '/home';
  static const aiChatbot = '/ai/chatbot';
  static const healthRecords = '/records';
  static const profile = '/profile';

  // ── Sub-screens (context.push) ────────────────────────────────────────────
  static const emergency = '/emergency';
  static const aiSymptomChecker = '/ai/symptom-checker';
  static const medicineTracker = '/medicine/tracker';
  static const medicineNearby = '/medicine/nearby';
  static const healthMonitoring = '/health/monitoring';
  static const videoConsultation = '/consultation/doctors';
  static const videoCall = '/consultation/call';
  static const chat = '/consultation/chat';
  static const prescriptionUpload = '/records/upload';
}

/// Central GoRouter configuration.
abstract final class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      // ── Auth ──────────────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        pageBuilder: (_, __) =>
            const NoTransitionPage(child: SplashScreen()),
      ),
      GoRoute(
        path: AppRoutes.onboarding1,
        name: 'onboarding1',
        builder: (_, __) => const OnboardingScreen1(),
      ),
      GoRoute(
        path: AppRoutes.onboarding2,
        name: 'onboarding2',
        builder: (_, __) => const OnboardingScreen2(),
      ),
      GoRoute(
        path: AppRoutes.onboarding3,
        name: 'onboarding3',
        builder: (_, __) => const OnboardingScreen3(),
      ),
      GoRoute(
        path: AppRoutes.language,
        name: 'language',
        builder: (_, __) => const LanguageSelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        builder: (_, __) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (_, __) => const LoginScreen(),
      ),

      // ── Root tabs ─────────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiChatbot,
        name: 'aiChatbot',
        builder: (_, __) => const AiChatbotScreen(),
      ),
      GoRoute(
        path: AppRoutes.healthRecords,
        name: 'healthRecords',
        builder: (_, __) => const HealthRecordsScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        name: 'profile',
        builder: (_, __) => const ProfileScreen(),
      ),

      // ── Sub-screens ───────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.emergency,
        name: 'emergency',
        builder: (_, __) => const EmergencyScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiSymptomChecker,
        name: 'aiSymptomChecker',
        builder: (_, __) => const AiSymptomCheckerScreen(),
      ),
      GoRoute(
        path: AppRoutes.medicineTracker,
        name: 'medicineTracker',
        builder: (_, __) => const MedicineTrackerScreen(),
      ),
      GoRoute(
        path: AppRoutes.medicineNearby,
        name: 'medicineNearby',
        builder: (_, __) => const MedicineAvailabilityScreen(),
      ),
      GoRoute(
        path: AppRoutes.healthMonitoring,
        name: 'healthMonitoring',
        builder: (_, __) => const HealthMonitoringScreen(),
      ),
      GoRoute(
        path: AppRoutes.videoConsultation,
        name: 'videoConsultation',
        builder: (_, __) => const VideoConsultationScreen(),
      ),
      GoRoute(
        path: AppRoutes.videoCall,
        name: 'videoCall',
        builder: (_, state) {
          final doctor = state.extra as DoctorModel?;
          return VideoCallScreen(
              doctor: doctor ?? DoctorModel.dummyList.first);
        },
      ),

      // ── Chat — accepts {'doctor': DoctorModel, 'appointmentId': String?}
      GoRoute(
        path: AppRoutes.chat,
        name: 'chat',
        builder: (_, state) {
          final extra =
              state.extra as Map<String, dynamic>? ?? {};
          final doctor =
              extra['doctor'] as DoctorModel? ??
              DoctorModel.dummyList.first;
          final appointmentId =
              extra['appointmentId'] as String?;
          return ChatScreen(
              doctor: doctor, appointmentId: appointmentId);
        },
      ),

      GoRoute(
        path: AppRoutes.prescriptionUpload,
        name: 'prescriptionUpload',
        builder: (_, __) => const PrescriptionUploadScreen(),
      ),
    ],
    errorBuilder: (_, state) => Scaffold(
      body: Center(
          child: Text('Route not found: ${state.uri}')),
    ),
  );
}
