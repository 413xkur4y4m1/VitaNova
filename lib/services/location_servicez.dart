//lib/services/location_servicez.dart
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class LocationService {
  // Obtener ubicación actual
  static Future<Position?> getCurrentPosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return null;
      }

      return await Geolocator.getCurrentPosition();
    } catch (e) {
      return null;
    }
  }

  // Convertir coordenadas a dirección
  static Future<String?> getAddressFromCoordinates(
      double latitude, double longitude) async {
    try {
      List<Placemark> placemarks =
          await placemarkFromCoordinates(latitude, longitude);

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        return '${place.street}, ${place.locality}, ${place.administrativeArea}';
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Buscar lugares usando Nominatim (OpenStreetMap)
  static Future<List<LocationSearchResult>> searchPlaces(String query) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5&countrycodes=mx',
      );

      final response = await http.get(
        url,
        headers: {'User-Agent': 'VitaNova/1.0'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data
            .map((item) => LocationSearchResult(
                  displayName: item['display_name'],
                  latitude: double.parse(item['lat']),
                  longitude: double.parse(item['lon']),
                ))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Mostrar diálogo de selección de ubicación
  static Future<String?> showLocationDialog(BuildContext context) async {
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Seleccionar Ubicación'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading:
                    const Icon(Icons.my_location, color: Color(0xFF2C5F8D)),
                title: const Text('Usar ubicación actual'),
                onTap: () async {
                  Navigator.pop(context, 'current');
                },
              ),
              ListTile(
                leading: const Icon(Icons.map, color: Color(0xFF2C5F8D)),
                title: const Text('Buscar en mapa'),
                onTap: () {
                  Navigator.pop(context, 'map');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // Abrir mapa con buscador
  static Future<MapLocation?> openMapPicker(
      BuildContext context, LatLng initialPosition) async {
    return Navigator.push<MapLocation>(
      context,
      MaterialPageRoute(
        builder: (context) => MapPickerScreen(
          initialPosition: initialPosition,
        ),
      ),
    );
  }
}

// Modelo para resultados de búsqueda
class LocationSearchResult {
  final String displayName;
  final double latitude;
  final double longitude;

  LocationSearchResult({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });
}

// Modelo para ubicación seleccionada
class MapLocation {
  final LatLng coordinates;
  final String address;

  MapLocation({
    required this.coordinates,
    required this.address,
  });
}

// ========== PANTALLA DE MAPA CON BUSCADOR ==========
class MapPickerScreen extends StatefulWidget {
  final LatLng initialPosition;

  const MapPickerScreen({super.key, required this.initialPosition});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late LatLng _selectedPosition;
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  List<LocationSearchResult> _searchResults = [];
  bool _isSearching = false;
  bool _showResults = false;

  @override
  void initState() {
    super.initState();
    _selectedPosition = widget.initialPosition;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchLocation() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _showResults = false;
    });

    final results = await LocationService.searchPlaces(query);

    setState(() {
      _searchResults = results;
      _isSearching = false;
      _showResults = results.isNotEmpty;
    });
  }

  void _selectSearchResult(LocationSearchResult result) {
    setState(() {
      _selectedPosition = LatLng(result.latitude, result.longitude);
      _showResults = false;
      _searchController.clear();
    });

    _mapController.move(_selectedPosition, 15.0);
  }

  Future<void> _confirmLocation() async {
    final address = await LocationService.getAddressFromCoordinates(
      _selectedPosition.latitude,
      _selectedPosition.longitude,
    );

    if (mounted && address != null) {
      Navigator.pop(
        context,
        MapLocation(
          coordinates: _selectedPosition,
          address: address,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Seleccionar Ubicación'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Mapa
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.initialPosition,
              initialZoom: 15.0,
              onTap: (_, position) {
                setState(() {
                  _selectedPosition = position;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.vitanova.app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedPosition,
                    width: 60,
                    height: 60,
                    child: const Icon(
                      Icons.location_on,
                      size: 60,
                      color: Color(0xFFE63946),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Barra de búsqueda
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Buscar dirección...',
                      prefixIcon:
                          const Icon(Icons.search, color: Color(0xFF6B7280)),
                      suffixIcon: _isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _showResults = false;
                                    });
                                  },
                                )
                              : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    onSubmitted: (_) => _searchLocation(),
                    onChanged: (value) {
                      if (value.isEmpty) {
                        setState(() {
                          _showResults = false;
                        });
                      }
                    },
                  ),
                ),

                // Resultados de búsqueda
                if (_showResults && _searchResults.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: _searchResults.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final result = _searchResults[index];
                        return ListTile(
                          leading: const Icon(Icons.location_on,
                              color: Color(0xFF2C5F8D)),
                          title: Text(
                            result.displayName,
                            style: const TextStyle(fontSize: 14),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _selectSearchResult(result),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          // Botón de confirmar
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: ElevatedButton(
              onPressed: _confirmLocation,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2C5F8D),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
              ),
              child: const Text(
                'Confirmar Ubicación',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),

          // Botón de ubicación actual
          Positioned(
            bottom: 100,
            right: 24,
            child: FloatingActionButton(
              onPressed: () async {
                final position = await LocationService.getCurrentPosition();
                if (position != null) {
                  final newPosition =
                      LatLng(position.latitude, position.longitude);
                  setState(() {
                    _selectedPosition = newPosition;
                  });
                  _mapController.move(newPosition, 15.0);
                }
              },
              backgroundColor: Colors.white,
              child: const Icon(Icons.my_location, color: Color(0xFF2C5F8D)),
            ),
          ),
        ],
      ),
    );
  }
}
