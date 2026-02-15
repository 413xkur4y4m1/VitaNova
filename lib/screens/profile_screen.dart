import 'package:barberia_demo/config/app_config.dart';
import 'package:barberia_demo/core/app_theme.dart';
import 'package:barberia_demo/services/auth_service.dart';
import 'package:barberia_demo/services/google_calendar_service.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final fullName = user?.userMetadata?['full_name'] as String?;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTheme.gold.withValues(alpha: 0.2),
                    child: const Icon(
                      Icons.person,
                      color: AppTheme.ink,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fullName ?? 'Cliente Premium',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(user?.email ?? ''),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.mail_outline),
                  title: Text('Correo del barbero'),
                  subtitle: Text(AppConfig.barberEmail),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.cloud_done_outlined),
                  title: const Text('Google Calendar'),
                  subtitle: Text(
                    GoogleCalendarService.instance.isSignedIn
                        ? 'Conectado'
                        : 'No conectado',
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      if (GoogleCalendarService.instance.isSignedIn) {
                        await GoogleCalendarService.instance.disconnect();
                      } else {
                        await GoogleCalendarService.instance.connect();
                      }
                      if (mounted) setState(() {});
                    },
                    child: Text(
                      GoogleCalendarService.instance.isSignedIn
                          ? 'Desconectar'
                          : 'Conectar',
                    ),
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    await AuthService.instance.signOut();
                  },
                  child: const Text('Cerrar sesion'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
