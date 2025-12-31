//lib/services/location_service.dart
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter/material.dart';

class LocationService {
  /// Verificar si los servicios de ubicación están habilitados
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Verificar el estado de los permisos
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  /// Solicitar permisos de ubicación
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  /// Obtener la ubicación actual del usuario
  Future<Position?> getCurrentLocation() async {
    try {
      // Verificar si el servicio está habilitado
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('❌ Servicios de ubicación deshabilitados');
        return null;
      }

      // Verificar permisos
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('❌ Permisos de ubicación denegados');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print('❌ Permisos de ubicación denegados permanentemente');
        return null;
      }

      // Obtener ubicación
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      print(
          '✅ Ubicación obtenida: ${position.latitude}, ${position.longitude}');
      return position;
    } catch (e) {
      print('❌ Error obteniendo ubicación: $e');
      return null;
    }
  }

  /// Calcular distancia entre dos puntos en kilómetros
  double calculateDistance(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    return Geolocator.distanceBetween(
          startLatitude,
          startLongitude,
          endLatitude,
          endLongitude,
        ) /
        1000; // Convertir a kilómetros
  }

  /// Obtener dirección desde coordenadas (geocoding inverso)
  Future<String?> getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        return '${place.street}, ${place.locality}, ${place.administrativeArea}';
      }
      return null;
    } catch (e) {
      print('❌ Error obteniendo dirección: $e');
      return null;
    }
  }

  /// Obtener coordenadas desde dirección (geocoding)
  Future<Position?> getCoordinatesFromAddress(String address) async {
    try {
      List<Location> locations = await locationFromAddress(address);
      if (locations.isNotEmpty) {
        return Position(
          latitude: locations[0].latitude,
          longitude: locations[0].longitude,
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0,
          headingAccuracy: 0,
        );
      }
      return null;
    } catch (e) {
      print('❌ Error obteniendo coordenadas: $e');
      return null;
    }
  }

  /// Stream de actualizaciones de ubicación en tiempo real
  Stream<Position> getLocationStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Actualizar cada 10 metros
      ),
    );
  }

  /// Abrir configuración de ubicación
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  /// Abrir configuración de permisos de la app
  Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }
}

/// Helper para mostrar diálogos de permisos
class LocationPermissionHelper {
  /// Solicitar permisos con diálogo explicativo
  static Future<Position?> requestLocationWithDialog(
    BuildContext context,
  ) async {
    final locationService = LocationService();

    // Verificar si el servicio está habilitado
    bool serviceEnabled = await locationService.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (context.mounted) {
        final result = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: const [
                Icon(Icons.location_off, color: Color(0xFFE63946)),
                SizedBox(width: 12),
                Text('Ubicación Deshabilitada'),
              ],
            ),
            content: const Text(
              'Los servicios de ubicación están deshabilitados. Por favor, habilítalos para encontrar enfermeras cerca de ti.',
              style: TextStyle(fontSize: 15, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2C5F8D),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Abrir Configuración'),
              ),
            ],
          ),
        );

        if (result == true) {
          await locationService.openLocationSettings();
        }
      }
      return null;
    }

    // Verificar permisos
    LocationPermission permission = await locationService.checkPermission();

    if (permission == LocationPermission.denied) {
      if (context.mounted) {
        final shouldRequest = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: const [
                Icon(Icons.location_on, color: Color(0xFF2C5F8D)),
                SizedBox(width: 12),
                Text('Permiso de Ubicación'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'VITA-NOVA necesita acceso a tu ubicación para:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 12),
                _PermissionReason(
                  icon: Icons.search,
                  text: 'Encontrar enfermeras cerca de ti',
                ),
                _PermissionReason(
                  icon: Icons.directions,
                  text: 'Calcular distancias y tiempos de llegada',
                ),
                _PermissionReason(
                  icon: Icons.map,
                  text: 'Mostrar tu ubicación en el mapa',
                ),
                SizedBox(height: 12),
                Text(
                  'Tu ubicación solo se usa cuando la app está activa.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Ahora no'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2C5F8D),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Permitir'),
              ),
            ],
          ),
        );

        if (shouldRequest != true) return null;
      }

      permission = await locationService.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      if (context.mounted) {
        final result = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: const [
                Icon(Icons.block, color: Color(0xFFE63946)),
                SizedBox(width: 12),
                Text('Permiso Denegado'),
              ],
            ),
            content: const Text(
              'Has denegado permanentemente el permiso de ubicación. Para usar esta función, debes habilitarlo manualmente en la configuración de la app.',
              style: TextStyle(fontSize: 15, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2C5F8D),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Abrir Configuración'),
              ),
            ],
          ),
        );

        if (result == true) {
          await locationService.openAppSettings();
        }
      }
      return null;
    }

    // Obtener ubicación
    return await locationService.getCurrentLocation();
  }

  /// Mostrar indicador de carga mientras se obtiene ubicación
  static Future<Position?> getLocationWithLoading(
    BuildContext context,
  ) async {
    Position? position;

    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  'Obteniendo ubicación...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      position = await requestLocationWithDialog(context);

      if (context.mounted) {
        Navigator.pop(context); // Cerrar loading
      }
    }

    return position;
  }
}

class _PermissionReason extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PermissionReason({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF2C5F8D)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
