import 'package:barberia_demo/models/appointment.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<void> ensureProfile({
    required String userId,
    required String email,
    required String fullName,
    String? phone,
  }) async {
    await _client.from('profiles').upsert({
      'id': userId,
      'email': email,
      'full_name': fullName,
      'phone': phone,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> createAppointment(Appointment appointment) async {
    await _client.from('appointments').insert(appointment.toMap());
  }

  Future<void> updateAppointmentEventId({
    required String appointmentId,
    required String googleEventId,
  }) async {
    await _client.from('appointments').update({
      'google_event_id': googleEventId,
    }).eq('id', appointmentId);
  }

  Stream<List<Appointment>> watchAppointments(String userId) {
    return _client
        .from('appointments')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('start_time')
        .map((rows) => rows.map(Appointment.fromMap).toList());
  }
}
