import 'package:barberia_demo/models/appointment.dart';
import 'package:barberia_demo/models/barber.dart';
import 'package:barberia_demo/models/service_option.dart';
import 'package:barberia_demo/services/google_calendar_service.dart';
import 'package:barberia_demo/services/notification_service.dart';
import 'package:barberia_demo/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class AppointmentService {
  AppointmentService._();

  static final AppointmentService instance = AppointmentService._();

  final SupabaseClient _client = Supabase.instance.client;

  Future<Appointment> bookAppointment({
    required Barber barber,
    required ServiceOption service,
    required DateTime startTime,
    required String notes,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Usuario no autenticado');
    }

    final endTime = startTime.add(Duration(minutes: service.durationMinutes));
    final appointment = Appointment(
      id: const Uuid().v4(),
      userId: user.id,
      barberId: barber.id,
      barberName: barber.name,
      barberEmail: barber.email,
      serviceId: service.id,
      serviceName: service.name,
      price: service.price,
      startTime: startTime,
      endTime: endTime,
      notes: notes,
      status: 'confirmed',
    );

    await SupabaseService.instance.createAppointment(appointment);

    String? eventId;
    try {
      eventId = await GoogleCalendarService.instance.createAppointmentEvent(
        appointment: appointment,
        clientEmail: user.email ?? '',
      );
      if (eventId.isNotEmpty) {
        await SupabaseService.instance.updateAppointmentEventId(
          appointmentId: appointment.id,
          googleEventId: eventId,
        );
      }
    } catch (_) {
      // Calendar is optional for demo; appointment still exists.
    }

    await NotificationService.instance.scheduleAppointmentNotification(
      appointment,
    );

    return appointment.copyWith(googleEventId: eventId);
  }
}
