import 'package:barberia_demo/core/app_theme.dart';
import 'package:barberia_demo/models/appointment.dart';
import 'package:barberia_demo/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      return const Center(child: Text('Inicia sesion para ver tus citas.'));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mis citas')),
      body: StreamBuilder<List<Appointment>>(
        stream: SupabaseService.instance.watchAppointments(user.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final appointments = snapshot.data ?? [];
          if (appointments.isEmpty) {
            return const Center(
              child: Text('Aun no tienes citas agendadas.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: appointments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final appointment = appointments[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.gold.withValues(alpha: 0.2),
                    child: const Icon(Icons.calendar_today, color: AppTheme.ink),
                  ),
                  title: Text(appointment.serviceName),
                  subtitle: Text(
                    '${appointment.barberName} · ${DateFormat('d MMM · HH:mm', 'es').format(appointment.startTime)}',
                  ),
                  trailing: Text(
                    '\$${appointment.price}',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: AppTheme.rust),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
