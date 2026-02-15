import 'package:barberia_demo/config/app_config.dart';
import 'package:barberia_demo/models/appointment.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart';
import 'package:http/http.dart' as http;

class GoogleCalendarService {
  GoogleCalendarService._();

  static final GoogleCalendarService instance = GoogleCalendarService._();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      CalendarApi.calendarScope,
      CalendarApi.calendarEventsScope,
    ],
  );

  GoogleSignInAccount? _currentUser;
  CalendarApi? _calendarApi;

  bool get isSignedIn => _googleSignIn.currentUser != null;

  Future<bool> connect() async {
    _currentUser = await _googleSignIn.signIn();
    if (_currentUser == null) {
      return false;
    }
    await _initCalendarApi();
    return true;
  }

  Future<void> disconnect() async {
    await _googleSignIn.disconnect();
    _calendarApi = null;
  }

  Future<void> _initCalendarApi() async {
    _currentUser ??= await _googleSignIn.signInSilently();
    if (_currentUser == null) {
      return;
    }
    final authHeaders = await _currentUser!.authHeaders;
    final client = GoogleAuthClient(authHeaders);
    _calendarApi = CalendarApi(client);
  }

  Future<CalendarApi> _ensureCalendarApi() async {
    if (_calendarApi != null) {
      return _calendarApi!;
    }
    await _initCalendarApi();
    if (_calendarApi == null) {
      final success = await connect();
      if (!success || _calendarApi == null) {
        throw Exception('No se pudo conectar Google Calendar');
      }
    }
    return _calendarApi!;
  }

  Future<String> createAppointmentEvent({
    required Appointment appointment,
    required String clientEmail,
  }) async {
    final api = await _ensureCalendarApi();
    final event = Event(
      summary: 'Cita ${appointment.serviceName} - ${appointment.barberName}',
      description: [
        'Servicio: ${appointment.serviceName}',
        'Barbero: ${appointment.barberName}',
        'Precio: \$${appointment.price}',
        if (appointment.notes.isNotEmpty) 'Notas: ${appointment.notes}',
      ].join('\n'),
      start: EventDateTime(
        dateTime: appointment.startTime,
      ),
      end: EventDateTime(
        dateTime: appointment.endTime,
      ),
      attendees: [
        EventAttendee(
          email: appointment.barberEmail,
          displayName: appointment.barberName,
        ),
        EventAttendee(
          email: clientEmail,
        ),
      ],
      reminders: EventReminders(
        useDefault: false,
        overrides: [
          EventReminder(method: 'popup', minutes: 60),
          EventReminder(method: 'email', minutes: 180),
        ],
      ),
    );

    final created = await api.events.insert(
      event,
      AppConfig.calendarId,
      sendUpdates: 'all',
    );

    return created.id ?? '';
  }
}

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }
}
