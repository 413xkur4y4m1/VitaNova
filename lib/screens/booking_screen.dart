import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vita_nova/models/general_models.dart';
import 'package:vita_nova/services/booking_service.dart';
import 'package:vita_nova/services/user_service.dart';
import 'package:vita_nova/services/location_servicez.dart';
import 'package:vita_nova/services/payment_service.dart';
import 'package:vita_nova/screens/payment_screen.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';

class BookingScreen extends StatefulWidget {
  final UserModel nurse;

  const BookingScreen({super.key, required this.nurse});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final BookingService _bookingService = BookingService();
  final UserService _userService = UserService();
  final _formKey = GlobalKey<FormState>();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  int _selectedHours = 4;
  String _selectedAddress = '';
  String _selectedServiceType = ServiceType.general;
  String? _notes;
  bool _isLoading = false;

  final List<int> _availableHours = [2, 4, 6, 8, 10, 12];

  // Helper para formatear fecha de manera segura
  String _formatDate(DateTime date) {
    try {
      final months = [
        'enero',
        'febrero',
        'marzo',
        'abril',
        'mayo',
        'junio',
        'julio',
        'agosto',
        'septiembre',
        'octubre',
        'noviembre',
        'diciembre'
      ];
      final weekdays = [
        'lunes',
        'martes',
        'miércoles',
        'jueves',
        'viernes',
        'sábado',
        'domingo'
      ];

      final weekday = weekdays[date.weekday - 1];
      final day = date.day;
      final month = months[date.month - 1];
      final year = date.year;

      return '${weekday[0].toUpperCase()}${weekday.substring(1)}, $day de $month de $year';
    } catch (e) {
      print('Error formateando fecha: $e');
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pricePerHour = widget.nurse.pricePerHour ?? 500;
    final totalPrice = pricePerHour * _selectedHours;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        title: const Text('Reservar Servicio'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Información de la enfermera
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              color: Colors.white,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: widget.nurse.profileImageUrl != null
                        ? NetworkImage(widget.nurse.profileImageUrl!)
                        : null,
                    backgroundColor: const Color(0xFF2C5F8D).withOpacity(0.1),
                    child: widget.nurse.profileImageUrl == null
                        ? Text(
                            widget.nurse.fullName[0].toUpperCase(),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2C5F8D),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.nurse.fullName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.nurse.specialty ?? 'Enfermera General',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star,
                            size: 16, color: Color(0xFFF59E0B)),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.nurse.rating?.toStringAsFixed(1) ?? "5.0"}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Formulario
            Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Selección de fecha
                    _buildSectionTitle('Fecha del servicio'),
                    const SizedBox(height: 12),
                    _buildDateSelector(),

                    const SizedBox(height: 24),

                    // Selección de hora
                    _buildSectionTitle('Hora de inicio'),
                    const SizedBox(height: 12),
                    _buildTimeSelector(),

                    const SizedBox(height: 24),

                    // Tipo de servicio
                    _buildSectionTitle('Tipo de servicio'),
                    const SizedBox(height: 12),
                    _buildServiceTypeSelector(),

                    const SizedBox(height: 24),

                    // Duración del servicio
                    _buildSectionTitle('Duración del servicio'),
                    const SizedBox(height: 12),
                    _buildHoursSelector(),

                    const SizedBox(height: 24),

                    // Ubicación
                    _buildSectionTitle('Ubicación del servicio'),
                    const SizedBox(height: 12),
                    _buildLocationSelector(),

                    const SizedBox(height: 24),

                    // Notas adicionales
                    _buildSectionTitle('Notas adicionales (opcional)'),
                    const SizedBox(height: 12),
                    _buildNotesField(),

                    const SizedBox(height: 32),

                    // Resumen de precio
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C5F8D).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF2C5F8D).withOpacity(0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Precio por hora',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                              Text(
                                '\$${pricePerHour.toStringAsFixed(0)} MXN',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A1A1A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Horas',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                              Text(
                                '$_selectedHours horas',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A1A1A),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1A1A1A),
                                ),
                              ),
                              Text(
                                '\$${totalPrice.toStringAsFixed(0)} MXN',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2C5F8D),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Botón de confirmar
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _confirmBooking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2C5F8D),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Text(
                                'Confirmar Reserva',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Color(0xFF1A1A1A),
      ),
    );
  }

  Widget _buildDateSelector() {
    return InkWell(
      onTap: () async {
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 90)),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: Color(0xFF2C5F8D),
                  onPrimary: Colors.white,
                  onSurface: Color(0xFF1A1A1A),
                ),
              ),
              child: child!,
            );
          },
        );

        if (picked != null && mounted) {
          setState(() {
            _selectedDate = picked;
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _selectedDate != null
                ? const Color(0xFF2C5F8D)
                : const Color(0xFFE5E7EB),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today,
              color: _selectedDate != null
                  ? const Color(0xFF2C5F8D)
                  : const Color(0xFF6B7280),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _selectedDate != null
                    ? _formatDate(_selectedDate!)
                    : 'Seleccionar fecha',
                style: TextStyle(
                  fontSize: 15,
                  color: _selectedDate != null
                      ? const Color(0xFF1A1A1A)
                      : const Color(0xFF9CA3AF),
                  fontWeight: _selectedDate != null
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 16, color: Color(0xFF6B7280)),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSelector() {
    return InkWell(
      onTap: () async {
        final TimeOfDay? picked = await showTimePicker(
          context: context,
          initialTime: _selectedTime ?? TimeOfDay.now(),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: Color(0xFF2C5F8D),
                  onPrimary: Colors.white,
                  onSurface: Color(0xFF1A1A1A),
                ),
              ),
              child: child!,
            );
          },
        );

        if (picked != null && mounted) {
          setState(() {
            _selectedTime = picked;
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _selectedTime != null
                ? const Color(0xFF2C5F8D)
                : const Color(0xFFE5E7EB),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.access_time,
              color: _selectedTime != null
                  ? const Color(0xFF2C5F8D)
                  : const Color(0xFF6B7280),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _selectedTime != null
                    ? _selectedTime!.format(context)
                    : 'Seleccionar hora',
                style: TextStyle(
                  fontSize: 15,
                  color: _selectedTime != null
                      ? const Color(0xFF1A1A1A)
                      : const Color(0xFF9CA3AF),
                  fontWeight: _selectedTime != null
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 16, color: Color(0xFF6B7280)),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceTypeSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedServiceType,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF6B7280)),
          style: const TextStyle(
            fontSize: 15,
            color: Color(0xFF1A1A1A),
            fontWeight: FontWeight.w600,
          ),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _selectedServiceType = newValue;
              });
            }
          },
          items: ServiceType.all.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Row(
                children: [
                  Icon(_getServiceIcon(value),
                      size: 20, color: const Color(0xFF2C5F8D)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(value)),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  IconData _getServiceIcon(String serviceType) {
    switch (serviceType) {
      case ServiceType.general:
        return Icons.medical_services_outlined;
      case ServiceType.geriatric:
        return Icons.elderly_outlined;
      case ServiceType.pediatric:
        return Icons.child_care_outlined;
      case ServiceType.postOperative:
        return Icons.healing_outlined;
      case ServiceType.chronic:
        return Icons.medication_outlined;
      case ServiceType.palliative:
        return Icons.favorite_border;
      case ServiceType.rehabilitation:
        return Icons.fitness_center_outlined;
      case ServiceType.injection:
        return Icons.vaccines_outlined;
      case ServiceType.wound:
        return Icons.healing;
      default:
        return Icons.more_horiz;
    }
  }

  Widget _buildHoursSelector() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _availableHours.map((hours) {
        final isSelected = _selectedHours == hours;
        return InkWell(
          onTap: () {
            setState(() {
              _selectedHours = hours;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF2C5F8D) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF2C5F8D)
                    : const Color(0xFFE5E7EB),
              ),
            ),
            child: Text(
              '$hours ${hours == 1 ? 'hora' : 'horas'}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF1A1A1A),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLocationSelector() {
    return InkWell(
      onTap: _handleLocationSelection,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _selectedAddress.isNotEmpty
                ? const Color(0xFF2C5F8D)
                : const Color(0xFFE5E7EB),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.location_on,
              color: _selectedAddress.isNotEmpty
                  ? const Color(0xFF2C5F8D)
                  : const Color(0xFF6B7280),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _selectedAddress.isNotEmpty
                    ? _selectedAddress
                    : 'Seleccionar ubicación',
                style: TextStyle(
                  fontSize: 15,
                  color: _selectedAddress.isNotEmpty
                      ? const Color(0xFF1A1A1A)
                      : const Color(0xFF9CA3AF),
                  fontWeight: _selectedAddress.isNotEmpty
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 16, color: Color(0xFF6B7280)),
          ],
        ),
      ),
    );
  }

  Future<void> _handleLocationSelection() async {
    final choice = await LocationService.showLocationDialog(context);

    if (choice == null || !mounted) return;

    if (choice == 'current') {
      await _getCurrentLocation();
    } else if (choice == 'map') {
      await _selectLocationOnMap();
    }
  }

  Future<void> _getCurrentLocation() async {
    final position = await LocationService.getCurrentPosition();

    if (position == null) {
      _showError('No se pudo obtener la ubicación actual');
      return;
    }

    final address = await LocationService.getAddressFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (address != null && mounted) {
      setState(() {
        _selectedAddress = address;
      });
    }
  }

  Future<void> _selectLocationOnMap() async {
    final position = await LocationService.getCurrentPosition();

    if (position == null) {
      _showError('No se pudo obtener la ubicación actual');
      return;
    }

    if (!mounted) return;

    final result = await LocationService.openMapPicker(
      context,
      LatLng(position.latitude, position.longitude),
    );

    if (result != null && mounted) {
      setState(() {
        _selectedAddress = result.address;
      });
    }
  }

  Widget _buildNotesField() {
    return TextFormField(
      maxLines: 4,
      onChanged: (value) {
        _notes = value;
      },
      decoration: InputDecoration(
        hintText: 'Ej: Necesito asistencia con...',
        hintStyle: const TextStyle(
          color: Color(0xFF9CA3AF),
          fontSize: 15,
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2C5F8D), width: 2),
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }

  // ✅ MÉTODO ACTUALIZADO CON EL FLUJO DE PAGO
  Future<void> _confirmBooking() async {
    if (_selectedDate == null) {
      _showError('Por favor selecciona una fecha');
      return;
    }

    if (_selectedTime == null) {
      _showError('Por favor selecciona una hora');
      return;
    }

    if (_selectedAddress.isEmpty) {
      _showError('Por favor selecciona una ubicación');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) throw Exception('Usuario no autenticado');

      // Obtener información del paciente
      final patientData = await _userService.getUserById(currentUser.uid);
      if (patientData == null) {
        throw Exception('No se pudieron cargar los datos del usuario');
      }

      // Combinar fecha y hora
      final scheduledDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );

      final totalPrice = (widget.nurse.pricePerHour ?? 500) * _selectedHours;

      // ✅ PASO 1: Crear la reserva PRIMERO
      final bookingId = await _bookingService.createBooking(
        nurseId: widget.nurse.uid,
        nurseName: widget.nurse.fullName,
        patientName: patientData.fullName,
        dateTime: scheduledDateTime,
        durationHours: _selectedHours,
        serviceType: _selectedServiceType,
        address: _selectedAddress,
        price: totalPrice,
        notes: _notes,
      );

      if (bookingId == null) {
        throw Exception('Error al crear la reserva');
      }

      // ✅ PASO 2: Obtener la reserva creada
      final booking = await _bookingService.getBooking(bookingId);
      if (booking == null) {
        throw Exception('Error al obtener la reserva');
      }

      if (mounted) {
        setState(() => _isLoading = false);

        // ✅ PASO 3: Navegar a pantalla de pago
        final paymentSuccess = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentScreen(booking: booking),
          ),
        );

        if (paymentSuccess == true) {
          // Pago exitoso
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('¡Reserva confirmada y pago procesado!'),
                backgroundColor: Color(0xFF06A77D),
              ),
            );

            // Volver al dashboard
            Navigator.popUntil(context, (route) => route.isFirst);
          }
        } else {
          // Pago cancelado - eliminar la reserva
          await _bookingService.cancelBooking(
            bookingId,
            'Pago cancelado por el usuario',
          );

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Reserva cancelada'),
                backgroundColor: Color(0xFFE63946),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Error al crear la reserva: ${e.toString()}');
      }
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFFE63946),
        ),
      );
    }
  }
}
