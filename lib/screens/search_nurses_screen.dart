import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vita_nova/models/models.dart';
import 'package:vita_nova/services/user_service.dart';
import 'package:vita_nova/services/location_service.dart';
import 'package:cached_network_image/cached_network_image.dart';

class SearchNursesScreen extends StatefulWidget {
  const SearchNursesScreen({super.key});

  @override
  State<SearchNursesScreen> createState() => _SearchNursesScreenState();
}

class _SearchNursesScreenState extends State<SearchNursesScreen> {
  final UserService _userService = UserService();
  final LocationService _locationService = LocationService();
  final TextEditingController _searchController = TextEditingController();

  Position? _userPosition;
  String? _selectedSpecialty;
  double _maxDistance = 10.0; // km
  double _maxPrice = 1000.0;
  bool _onlyAvailable = true;
  bool _isLoadingLocation = false;

  final List<String> _specialties = [
    'Todas',
    'Geriátrica',
    'Pediátrica',
    'Cuidados Intensivos',
    'Domiciliaria',
    'Postoperatoria',
    'Crónica',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUserLocation() async {
    setState(() => _isLoadingLocation = true);

    final position = await _locationService.getCurrentLocation();

    if (mounted) {
      setState(() {
        _userPosition = position;
        _isLoadingLocation = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        title: const Text(
          'Buscar Enfermeras',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Barra de búsqueda
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre...',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 15,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFF6B7280),
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  onChanged: (value) => setState(() {}),
                ),

                // ✅ INDICADOR DE UBICACIÓN
                if (_isLoadingLocation)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Obteniendo tu ubicación...',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_userPosition != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 16,
                          color: Color(0xFF06A77D),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Buscando cerca de ti',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF06A77D),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _loadUserLocation,
                          child: const Text(
                            'Actualizar',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Chips de filtros activos
          if (_selectedSpecialty != null ||
              _maxDistance != 10.0 ||
              _maxPrice != 1000.0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.white,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (_selectedSpecialty != null &&
                        _selectedSpecialty != 'Todas')
                      _buildFilterChip(
                        label: _selectedSpecialty!,
                        onRemove: () {
                          setState(() => _selectedSpecialty = null);
                        },
                      ),
                    if (_maxDistance != 10.0)
                      _buildFilterChip(
                        label: '${_maxDistance.toStringAsFixed(0)} km',
                        onRemove: () {
                          setState(() => _maxDistance = 10.0);
                        },
                      ),
                    if (_maxPrice != 1000.0)
                      _buildFilterChip(
                        label: '\$${_maxPrice.toStringAsFixed(0)}',
                        onRemove: () {
                          setState(() => _maxPrice = 1000.0);
                        },
                      ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedSpecialty = null;
                          _maxDistance = 10.0;
                          _maxPrice = 1000.0;
                          _onlyAvailable = true;
                        });
                      },
                      icon: const Icon(Icons.clear_all, size: 18),
                      label: const Text('Limpiar filtros'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFE63946),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Lista de enfermeras
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _userService.getNurses(
                specialty:
                    _selectedSpecialty != null && _selectedSpecialty != 'Todas'
                        ? _selectedSpecialty
                        : null,
                isAvailable: _onlyAvailable ? true : null,
                maxPrice: _maxPrice,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState();
                }

                var nurses = snapshot.data!;

                // ✅ FILTRAR POR TEXTO DE BÚSQUEDA
                if (_searchController.text.isNotEmpty) {
                  nurses = nurses
                      .where((nurse) => nurse.fullName
                          .toLowerCase()
                          .contains(_searchController.text.toLowerCase()))
                      .toList();
                }

                // ✅ FILTRAR Y ORDENAR POR DISTANCIA
                if (_userPosition != null) {
                  // Solo mostrar enfermeras con ubicación configurada
                  nurses =
                      nurses.where((nurse) => nurse.location != null).toList();

                  // Filtrar por distancia máxima
                  nurses = nurses.where((nurse) {
                    double distance = _locationService.calculateDistance(
                      _userPosition!.latitude,
                      _userPosition!.longitude,
                      nurse.location!.latitude,
                      nurse.location!.longitude,
                    );
                    return distance <= _maxDistance;
                  }).toList();

                  // Ordenar por distancia (más cercanos primero)
                  nurses.sort((a, b) {
                    double distA = _locationService.calculateDistance(
                      _userPosition!.latitude,
                      _userPosition!.longitude,
                      a.location!.latitude,
                      a.location!.longitude,
                    );

                    double distB = _locationService.calculateDistance(
                      _userPosition!.latitude,
                      _userPosition!.longitude,
                      b.location!.latitude,
                      b.location!.longitude,
                    );

                    return distA.compareTo(distB);
                  });
                }

                if (nurses.isEmpty) {
                  return _buildNoResultsState();
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: nurses.length,
                  itemBuilder: (context, index) {
                    return _buildNurseCard(nurses[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required VoidCallback onRemove,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF2C5F8D).withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2C5F8D)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2C5F8D),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close,
              size: 16,
              color: Color(0xFF2C5F8D),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNurseCard(UserModel nurse) {
    double? distance;
    if (_userPosition != null && nurse.location != null) {
      distance = _locationService.calculateDistance(
        _userPosition!.latitude,
        _userPosition!.longitude,
        nurse.location!.latitude,
        nurse.location!.longitude,
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // TODO: Navegar a perfil de enfermera
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: const Color(0xFFE5E7EB), width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: nurse.profileImageUrl != null
                        ? CachedNetworkImage(
                            imageUrl: nurse.profileImageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                                child: CircularProgressIndicator()),
                            errorWidget: (context, url, error) =>
                                _buildAvatarPlaceholder(nurse.fullName),
                          )
                        : _buildAvatarPlaceholder(nurse.fullName),
                  ),
                ),

                const SizedBox(width: 16),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nurse.fullName,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                          ),
                          if (nurse.isVerified)
                            const Icon(
                              Icons.verified,
                              size: 20,
                              color: Color(0xFF06A77D),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        nurse.specialty ?? 'Enfermera General',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.star,
                              size: 16, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 4),
                          Text(
                            '${nurse.rating?.toStringAsFixed(1) ?? "5.0"}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${nurse.reviewCount ?? 0})',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          if (distance != null) ...[
                            const SizedBox(width: 12),
                            const Icon(
                              Icons.location_on,
                              size: 16,
                              color: Color(0xFF6B7280),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${distance.toStringAsFixed(1)} km',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '\$${nurse.pricePerHour?.toStringAsFixed(0) ?? "500"}/hr',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2C5F8D),
                            ),
                          ),
                          if (nurse.isAvailable == true)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF06A77D).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Disponible',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF06A77D),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarPlaceholder(String name) {
    return Container(
      color: const Color(0xFFE8ECF0),
      child: Center(
        child: Text(
          name[0].toUpperCase(),
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2C5F8D),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFB),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off,
                size: 64,
                color: Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No hay enfermeras disponibles',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Intenta ajustar los filtros de búsqueda',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B7280),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFB),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.filter_alt_off,
                size: 64,
                color: Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Sin resultados',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'No encontramos enfermeras con estos filtros',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B7280),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _selectedSpecialty = null;
                  _maxDistance = 10.0;
                  _maxPrice = 1000.0;
                  _onlyAvailable = true;
                  _searchController.clear();
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Limpiar filtros'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2C5F8D),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.7,
            minChildSize: 0.5,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) {
              return Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Filtros',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),

                  // Contenido con scroll
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(20),
                      children: [
                        // Especialidad
                        const Text(
                          'Especialidad',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _specialties.map((specialty) {
                            final isSelected = _selectedSpecialty == specialty;
                            return FilterChip(
                              label: Text(specialty),
                              selected: isSelected,
                              onSelected: (selected) {
                                setModalState(() {
                                  setState(() {
                                    _selectedSpecialty =
                                        selected ? specialty : null;
                                  });
                                });
                              },
                              backgroundColor: Colors.white,
                              selectedColor:
                                  const Color(0xFF2C5F8D).withOpacity(0.1),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? const Color(0xFF2C5F8D)
                                    : const Color(0xFF6B7280),
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              side: BorderSide(
                                color: isSelected
                                    ? const Color(0xFF2C5F8D)
                                    : const Color(0xFFE5E7EB),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 24),

                        // Distancia máxima
                        Text(
                          'Distancia máxima: ${_maxDistance.toStringAsFixed(0)} km',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Slider(
                          value: _maxDistance,
                          min: 1,
                          max: 50,
                          divisions: 49,
                          label: '${_maxDistance.toStringAsFixed(0)} km',
                          activeColor: const Color(0xFF2C5F8D),
                          onChanged: (value) {
                            setModalState(() {
                              setState(() {
                                _maxDistance = value;
                              });
                            });
                          },
                        ),

                        const SizedBox(height: 24),

                        // Precio máximo
                        Text(
                          'Precio máximo: \$${_maxPrice.toStringAsFixed(0)}/hr',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Slider(
                          value: _maxPrice,
                          min: 100,
                          max: 2000,
                          divisions: 38,
                          label: '\$${_maxPrice.toStringAsFixed(0)}',
                          activeColor: const Color(0xFF2C5F8D),
                          onChanged: (value) {
                            setModalState(() {
                              setState(() {
                                _maxPrice = value;
                              });
                            });
                          },
                        ),

                        const SizedBox(height: 24),

                        // Solo disponibles
                        SwitchListTile(
                          title: const Text(
                            'Solo mostrar disponibles',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          value: _onlyAvailable,
                          activeColor: const Color(0xFF2C5F8D),
                          onChanged: (value) {
                            setModalState(() {
                              setState(() {
                                _onlyAvailable = value;
                              });
                            });
                          },
                        ),
                      ],
                    ),
                  ),

                  // Footer con botón
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2C5F8D),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Aplicar filtros',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
