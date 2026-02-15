import 'package:barberia_demo/core/app_theme.dart';
import 'package:barberia_demo/core/demo_data.dart';
import 'package:barberia_demo/models/barber.dart';
import 'package:barberia_demo/models/service_option.dart';
import 'package:barberia_demo/screens/booking/booking_success_screen.dart';
import 'package:barberia_demo/services/appointment_service.dart';
import 'package:barberia_demo/services/google_calendar_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  ServiceOption? _selectedService;
  Barber? _selectedBarber;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isSubmitting = false;

  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      initialDate: _selectedDate ?? now,
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? const TimeOfDay(hour: 11, minute: 0),
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  DateTime? _buildStartDateTime() {
    if (_selectedDate == null || _selectedTime == null) return null;
    return DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
  }

  Future<void> _submit() async {
    if (_selectedService == null || _selectedBarber == null) {
      _showSnack('Selecciona servicio y barbero.');
      return;
    }
    final startTime = _buildStartDateTime();
    if (startTime == null) {
      _showSnack('Selecciona fecha y hora.');
      return;
    }
    if (startTime.isBefore(DateTime.now())) {
      _showSnack('La cita debe ser en el futuro.');
      return;
    }
    if (!GoogleCalendarService.instance.isSignedIn) {
      _showSnack('Conecta Google Calendar para confirmar la cita.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final appointment = await AppointmentService.instance.bookAppointment(
        barber: _selectedBarber!,
        service: _selectedService!,
        startTime: startTime,
        notes: _notesController.text.trim(),
      );

      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BookingSuccessScreen(appointment: appointment),
        ),
      );
    } catch (e) {
      _showSnack('No se pudo agendar: $e');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final calendarConnected = GoogleCalendarService.instance.isSignedIn;
    final startTime = _buildStartDateTime();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agendar cita'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(context, 'Servicio'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: DemoData.services.map((service) {
                  final selected = _selectedService?.id == service.id;
                  return ChoiceChip(
                    label: Text('${service.name} · \$${service.price}'),
                    selected: selected,
                    selectedColor: AppTheme.gold.withValues(alpha: 0.3),
                    onSelected: (_) {
                      setState(() => _selectedService = service);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              _sectionTitle(context, 'Barbero'),
              const SizedBox(height: 12),
              Column(
                children: DemoData.barbers.map((barber) {
                  final selected = _selectedBarber?.id == barber.id;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      onTap: () => setState(() => _selectedBarber = barber),
                      leading: CircleAvatar(
                        backgroundColor: selected
                            ? AppTheme.gold.withValues(alpha: 0.3)
                            : AppTheme.sand,
                        child: const Icon(
                          Icons.content_cut,
                          color: AppTheme.ink,
                        ),
                      ),
                      title: Text(barber.name),
                      subtitle:
                          Text('${barber.years} anos · ${barber.rating}'),
                      trailing: selected
                          ? const Icon(Icons.check_circle, color: AppTheme.gold)
                          : const Icon(Icons.circle_outlined),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              _sectionTitle(context, 'Fecha y hora'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.date_range),
                      label: Text(
                        _selectedDate == null
                            ? 'Seleccionar fecha'
                            : DateFormat('EEE, d MMM', 'es')
                                .format(_selectedDate!),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.access_time),
                      label: Text(
                        _selectedTime == null
                            ? 'Seleccionar hora'
                            : _selectedTime!.format(context),
                      ),
                    ),
                  ),
                ],
              ),
              if (startTime != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Cita: ${DateFormat('d MMM y · HH:mm', 'es').format(startTime)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
              const SizedBox(height: 24),
              _sectionTitle(context, 'Notas'),
              const SizedBox(height: 12),
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Detalles o preferencias especiales',
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(
                      calendarConnected
                          ? Icons.check_circle
                          : Icons.cloud_off_outlined,
                      color:
                          calendarConnected ? AppTheme.gold : Colors.grey[400],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        calendarConnected
                            ? 'Google Calendar conectado. El barbero recibira un correo.'
                            : 'Conecta Google Calendar para enviar la cita por correo.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final connected =
                            await GoogleCalendarService.instance.connect();
                        if (!mounted) return;
                        setState(() {});
                        if (!connected) {
                          _showSnack('No se pudo conectar Google Calendar.');
                        }
                      },
                      child: Text(
                        calendarConnected ? 'Listo' : 'Conectar',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Confirmar cita'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.headlineSmall,
    );
  }
}
