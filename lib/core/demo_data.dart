import 'package:barberia_demo/config/app_config.dart';
import 'package:barberia_demo/models/barber.dart';
import 'package:barberia_demo/models/service_option.dart';

class DemoData {
  static const List<Barber> barbers = [
    Barber(
      id: 'barber-1',
      name: 'Dano Alexper',
      email: AppConfig.barberEmail,
      rating: 4.9,
      years: 12,
      specialties: ['Fade', 'Beard', 'Classic'],
    ),
    Barber(
      id: 'barber-2',
      name: 'Marco Reyes',
      email: AppConfig.barberEmail,
      rating: 4.7,
      years: 8,
      specialties: ['Line up', 'Texture'],
    ),
    Barber(
      id: 'barber-3',
      name: 'Luz Navarro',
      email: AppConfig.barberEmail,
      rating: 4.8,
      years: 10,
      specialties: ['Shave', 'Color'],
    ),
  ];

  static const List<ServiceOption> services = [
    ServiceOption(
      id: 'service-1',
      name: 'Corte Clasico',
      durationMinutes: 45,
      price: 320,
      description: 'Corte premium con lavado y acabado mate.',
    ),
    ServiceOption(
      id: 'service-2',
      name: 'Fade + Barba',
      durationMinutes: 60,
      price: 450,
      description: 'Degradado alto, perfilado y toallas calientes.',
    ),
    ServiceOption(
      id: 'service-3',
      name: 'Afeitado Ritual',
      durationMinutes: 35,
      price: 280,
      description: 'Navaja, vapor y mascarilla calmante.',
    ),
    ServiceOption(
      id: 'service-4',
      name: 'Combo Ejecutivo',
      durationMinutes: 75,
      price: 520,
      description: 'Corte, barba y masaje capilar.',
    ),
  ];
}
