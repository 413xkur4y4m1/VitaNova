import 'package:barberia_demo/config/app_config.dart';
import 'package:barberia_demo/core/app_theme.dart';
import 'package:barberia_demo/screens/auth/login_screen.dart';
import 'package:barberia_demo/screens/auth/update_password_screen.dart';
import 'package:barberia_demo/screens/root_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BarberiaApp extends StatelessWidget {
  const BarberiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: const Locale('es'),
      supportedLocales: const [
        Locale('es'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = auth.currentSession;
        final event = snapshot.data?.event;

        if (event == AuthChangeEvent.passwordRecovery) {
          return const UpdatePasswordScreen();
        }

        if (session == null) {
          return const LoginScreen();
        }

        return const RootShell();
      },
    );
  }
}
