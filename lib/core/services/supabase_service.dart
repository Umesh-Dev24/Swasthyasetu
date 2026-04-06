/// SupabaseService — single gateway for all Supabase database operations.
///
/// Initialise Supabase before calling anything:
///   await Supabase.initialize(url: ..., anonKey: ...);
///
/// Then access via:  SupabaseService.instance.fetchDoctors()
library;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/api_keys.dart';
import '../models/appointment_model.dart';
import '../models/medicine_model.dart';
import '../../features/doctor/doctor_model.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  /// UUID of the demo patient — hard-coded until login is implemented.
  static const String kDemoPatientId =
      '00000000-0000-0000-0000-000000000001';

  SupabaseClient get _db => Supabase.instance.client;

  // ── Doctors ────────────────────────────────────────────────────────────────

  Future<List<DoctorModel>> fetchDoctors() async {
    try {
      final data = await _db
          .from('doctors')
          .select('*, users!user_id(name)');
      return (data as List<dynamic>)
          .map((e) => DoctorModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[Supabase] fetchDoctors error: $e — using dummy list');
      return DoctorModel.dummyList;
    }
  }

  // ── Medicines ──────────────────────────────────────────────────────────────

  Future<List<MedicineModel>> fetchMedicines() async {
    try {
      final data = await _db
          .from('medicines')
          .select()
          .eq('patient_id', kDemoPatientId)
          .order('created_at');
      return (data as List<dynamic>)
          .map((e) => MedicineModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[Supabase] fetchMedicines error: $e');
      return [];
    }
  }

  Future<void> toggleMedicineTaken(String medicineId, {required bool taken}) async {
    try {
      await _db.from('medicines').update({
        'taken_today': taken,
        'last_taken': taken ? DateTime.now().toIso8601String() : null,
      }).eq('id', medicineId);
    } catch (e) {
      debugPrint('[Supabase] toggleMedicineTaken error: $e');
    }
  }

  Future<MedicineModel?> addMedicine({
    required String name,
    required String dosage,
    required String timing,
    String frequency = 'Once daily',
    String? instructions,
  }) async {
    try {
      final row = await _db.from('medicines').insert({
        'patient_id': kDemoPatientId,
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'timing': timing,
        'instructions': instructions,
        'taken_today': false,
      }).select().single();
      return MedicineModel.fromJson(row);
    } catch (e) {
      debugPrint('[Supabase] addMedicine error: $e');
      return null;
    }
  }

  Future<void> deleteMedicine(String medicineId) async {
    try {
      await _db.from('medicines').delete().eq('id', medicineId);
    } catch (e) {
      debugPrint('[Supabase] deleteMedicine error: $e');
    }
  }

  // ── Appointments ──────────────────────────────────────────────────────────

  Future<List<AppointmentModel>> fetchAppointments() async {
    try {
      final data = await _db
          .from('appointments')
          .select(
              '*, doctors!doctor_id(specialization, users!user_id(name))')
          .eq('patient_id', kDemoPatientId)
          .order('appointment_date', ascending: false);
      return (data as List<dynamic>)
          .map((e) =>
              AppointmentModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[Supabase] fetchAppointments error: $e');
      return [];
    }
  }

  Future<AppointmentModel?> bookAppointment({
    required String doctorSupabaseId,
    required DateTime date,
    required String time,
    required String agoraChannel,
    String? notes,
  }) async {
    try {
      final row = await _db.from('appointments').insert({
        'patient_id': kDemoPatientId,
        'doctor_id': doctorSupabaseId,
        'appointment_date': date.toIso8601String().split('T').first,
        'appointment_time': time,
        'status': 'pending',
        'type': 'video',
        'notes': notes,
        'agora_channel': agoraChannel,
      }).select(
              '*, doctors!doctor_id(specialization, users!user_id(name))')
          .single();
      return AppointmentModel.fromJson(row);
    } catch (e) {
      debugPrint('[Supabase] bookAppointment error: $e');
      return null;
    }
  }

  // ── Prescriptions ─────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchPrescriptions() async {
    try {
      final data = await _db
          .from('prescriptions')
          .select(
              '*, doctors!doctor_id(specialization, users!user_id(name))')
          .eq('patient_id', kDemoPatientId)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(data as List);
    } catch (e) {
      debugPrint('[Supabase] fetchPrescriptions error: $e');
      return [];
    }
  }

  // ── User profile ──────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> fetchUserProfile() async {
    try {
      final data = await _db
          .from('users')
          .select()
          .eq('id', kDemoPatientId)
          .maybeSingle();
      return data;
    } catch (e) {
      debugPrint('[Supabase] fetchUserProfile error: $e');
      return null;
    }
  }

  Future<void> updateUserProfile({
    String? name,
    String? phone,
    String? bloodGroup,
    String? preferredLanguage,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;
      if (bloodGroup != null) updates['blood_group'] = bloodGroup;
      if (preferredLanguage != null) {
        updates['preferred_language'] = preferredLanguage;
      }
      if (updates.isEmpty) return;
      await _db
          .from('users')
          .update(updates)
          .eq('id', kDemoPatientId);
    } catch (e) {
      debugPrint('[Supabase] updateUserProfile error: $e');
    }
  }

  // ── Prescription Storage + Save ───────────────────────────────────────────

  /// Uploads [imageBytes] to the `prescriptions` Supabase Storage bucket.
  /// Returns the public URL on success, or `null` on failure.
  Future<String?> uploadPrescriptionImage(
    Uint8List imageBytes, {
    String ext = 'jpg',
  }) async {
    try {
      final path =
          '$kDemoPatientId/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _db.storage.from('prescriptions').uploadBinary(
            path,
            imageBytes,
            fileOptions: FileOptions(
              contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
              upsert: false,
            ),
          );
      return _db.storage.from('prescriptions').getPublicUrl(path);
    } catch (e) {
      debugPrint('[Supabase] uploadPrescriptionImage error: $e');
      return null; // Storage bucket may not exist yet — degrade gracefully
    }
  }

  /// Inserts a prescription record and returns the new row's UUID.
  Future<String?> savePrescription({
    required String doctorName,
    required String diagnosis,
    String? notes,
    String? imageUrl,
    DateTime? prescribedDate,
    String? followUpDate,
  }) async {
    try {
      final row = await _db.from('prescriptions').insert({
        'patient_id': kDemoPatientId,
        'doctor_name_text': doctorName.isEmpty ? null : doctorName,
        'diagnosis': diagnosis.isEmpty ? null : diagnosis,
        'instructions': notes?.isEmpty == true ? null : notes,
        'image_url': imageUrl,
        'prescribed_date':
            (prescribedDate ?? DateTime.now()).toIso8601String().split('T').first,
        'follow_up_date': followUpDate,
      }).select().single();
      return row['id'] as String?;
    } catch (e) {
      debugPrint('[Supabase] savePrescription error: $e');
      return null;
    }
  }

  /// Bulk-inserts medicines from a prescription into the `medicines` table.
  Future<void> addMedicinesFromPrescription({
    required String prescriptionId,
    required List<Map<String, String>> medicines,
  }) async {
    if (medicines.isEmpty) return;
    try {
      final rows = medicines
          .map((m) => {
                'patient_id': kDemoPatientId,
                'prescription_id': prescriptionId,
                'name': m['name'] ?? '',
                'dosage': m['dosage'] ?? '1 dose',
                'frequency': m['frequency'] ?? 'Once daily',
                'timing': m['timing'] ?? 'Morning',
                'instructions': m['instruction'],
                'taken_today': false,
              })
          .toList();
      await _db.from('medicines').insert(rows);
    } catch (e) {
      debugPrint('[Supabase] addMedicinesFromPrescription error: $e');
    }
  }

  // ── Static init helper ────────────────────────────────────────────────────

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: ApiKeys.supabaseUrl,
      anonKey: ApiKeys.supabaseAnonKey,
      debug: kDebugMode,
    );
    debugPrint('[Supabase] ✓ Initialized');
  }
}
