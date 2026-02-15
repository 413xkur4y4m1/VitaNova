import 'package:barberia_demo/screens/appointments_screen.dart';
import 'package:barberia_demo/screens/booking/booking_screen.dart';
import 'package:barberia_demo/screens/home_screen.dart';
import 'package:barberia_demo/screens/profile_screen.dart';
import 'package:barberia_demo/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    BookingScreen(),
    AppointmentsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _ensureProfile();
  }

  Future<void> _ensureProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final fullName = user.userMetadata?['full_name'] as String? ?? '';
    final phone = user.userMetadata?['phone'] as String?;
    try {
      await SupabaseService.instance.ensureProfile(
        userId: user.id,
        email: user.email ?? '',
        fullName: fullName,
        phone: phone,
      );
    } catch (_) {
      // Non-blocking; profile will be retried next launch.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        type: BottomNavigationBarType.fixed,
        onTap: (value) => setState(() => _index = value),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Inicio',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.event_available_outlined),
            label: 'Agendar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            label: 'Citas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
