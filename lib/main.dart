//lib/main.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:vita_nova/app_theme.dart';
import 'package:vita_nova/firebase_options.dart';
import 'package:vita_nova/screens/auth_screen.dart';
import 'package:vita_nova/screens/onboarding_screen.dart';
import 'package:vita_nova/screens/patient_dashboard.dart';
import 'package:vita_nova/screens/nurse_dashboard.dart';
import 'package:vita_nova/models/models.dart';
import 'package:vita_nova/services/user_service.dart';
import 'package:vita_nova/services/supabase_service.dart';
import 'package:vita_nova/services/payment_service.dart'; // ✅ NUEVO IMPORT

void main() async {
  // CRÍTICO: Asegurar inicialización de Flutter
  WidgetsFlutterBinding.ensureInitialized();

  // Configurar orientación (solo portrait)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // PASO 1: Inicializar Firebase PRIMERO
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('✅ Firebase inicializado correctamente');
  } catch (e) {
    print('❌ Error al inicializar Firebase: $e');
    // Si falla Firebase, no podemos continuar
    runApp(const ErrorApp(
      error: 'No se pudo inicializar Firebase. Verifica tu configuración.',
    ));
    return;
  }

  // PASO 2: Inicializar Supabase (opcional, no bloqueante)
  try {
    await SupabaseService.initialize();
  } catch (e) {
    print('⚠️ Error al inicializar Supabase: $e');
    print('⚠️ La app funcionará pero sin subida de imágenes');
  }

  // PASO 3: Inicializar Stripe (NUEVO) ✅
  try {
    await PaymentService.initializeStripe();
    print('✅ Stripe inicializado correctamente');
  } catch (e) {
    print('❌ Error al inicializar Stripe: $e');
    print('⚠️ La app funcionará pero sin pagos');
  }

  // Configurar la barra de estado
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // PASO 4: Iniciar la app
  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: const VitaNovaApp(),
    ),
  );
}

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }
}

class VitaNovaApp extends StatelessWidget {
  const VitaNovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'VITA-NOVA',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.lightTheme,
          themeMode: themeProvider.themeMode,

          // Pantalla inicial con verificación de autenticación
          home: const AuthWrapper(),

          // Rutas nombradas
          routes: {
            '/onboarding': (context) => const OnboardingScreen(),
            '/auth': (context) => const AuthScreen(),
            '/patient-dashboard': (context) => const PatientDashboard(),
            '/nurse-dashboard': (context) => const NurseDashboard(),
          },
        );
      },
    );
  }
}

/// Widget que determina qué pantalla mostrar según autenticación y rol
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Mientras se verifica la autenticación
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        // Si hay un error
        if (snapshot.hasError) {
          return ErrorScreen(
            error: 'Error de autenticación: ${snapshot.error}',
          );
        }

        // Si hay un usuario autenticado
        if (snapshot.hasData && snapshot.data != null) {
          // Verificar el rol del usuario y redirigir al dashboard correcto
          return FutureBuilder<UserModel?>(
            future: UserService().getCurrentUserData(),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const SplashScreen();
              }

              if (userSnapshot.hasError) {
                print(
                    '❌ Error obteniendo datos del usuario: ${userSnapshot.error}');
                // Si hay error, cerrar sesión y volver al login
                FirebaseAuth.instance.signOut();
                return const OnboardingScreen();
              }

              final user = userSnapshot.data;

              if (user == null) {
                // Si no hay datos del usuario, cerrar sesión y volver al onboarding
                print('⚠️ Usuario sin datos en Firestore, cerrando sesión');
                FirebaseAuth.instance.signOut();
                return const OnboardingScreen();
              }

              // Redirigir según el rol
              print(
                  '✅ Usuario autenticado: ${user.fullName} (${user.roleDisplayName})');

              if (user.role == UserRole.patient) {
                return const PatientDashboard();
              } else {
                return const NurseDashboard();
              }
            },
          );
        }

        // Si no hay usuario autenticado, mostrar onboarding
        return const OnboardingScreen();
      },
    );
  }
}

/// Splash screen mientras carga
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo con gradiente
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2C5F8D), Color(0xFF00B4A8)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2C5F8D).withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.local_hospital,
                size: 64,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'VITA-NOVA',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2C5F8D),
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Cuidado Conectado',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Color(0xFF6B7280),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 40),
            // Loading indicator
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2C5F8D)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pantalla de error
class ErrorScreen extends StatelessWidget {
  final String error;

  const ErrorScreen({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE63946).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Color(0xFFE63946),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Error de Configuración',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A1A),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  error,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF6B7280),
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: () {
                    // Reintentar
                    SystemNavigator.pop();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2C5F8D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// App de error para cuando Firebase falla completamente
class ErrorApp extends StatelessWidget {
  final String error;

  const ErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ErrorScreen(error: error),
    );
  }
}
