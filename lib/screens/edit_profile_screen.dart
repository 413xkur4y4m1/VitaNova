import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ IMPORTANTE: Importar para GeoPoint
import 'package:vita_nova/services/user_service.dart';
import 'package:vita_nova/models/models.dart';
import 'package:vita_nova/services/supabase_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:latlong2/latlong.dart';
import 'package:vita_nova/screens/auth_screen.dart';
import 'package:vita_nova/services/location_servicez.dart';
import 'package:vita_nova/widgets/image_viewer_widget.dart';

class EditProfileScreen extends StatefulWidget {
  final UserModel user;

  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final UserService _userService = UserService();
  final SupabaseService _supabaseService = SupabaseService();

  bool _isLoading = false;
  bool _isUploadingPhoto = false;
  File? _selectedImage;
  GeoPoint? _selectedLocation; // ✅ Usar GeoPoint nativo de Firestore

  late TextEditingController _fullNameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _specialtyController;
  late TextEditingController _experienceController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(text: widget.user.fullName);
    _phoneController = TextEditingController(text: widget.user.phone);
    _addressController = TextEditingController(text: widget.user.address);
    _specialtyController = TextEditingController(text: widget.user.specialty);
    _experienceController = TextEditingController(text: widget.user.experience);
    _descriptionController =
        TextEditingController(text: widget.user.description);
    _priceController = TextEditingController(
      text: widget.user.pricePerHour?.toString() ?? '',
    );

    // Inicializar ubicación si existe
    if (widget.user.location != null) {
      _selectedLocation = widget.user.location;
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _specialtyController.dispose();
    _experienceController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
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
        _addressController.text = address;
        // ✅ Crear GeoPoint nativo de Firestore
        _selectedLocation = GeoPoint(position.latitude, position.longitude);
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
        _addressController.text = result.address;
        // ✅ Crear GeoPoint nativo de Firestore
        _selectedLocation = GeoPoint(
          result.coordinates.latitude,
          result.coordinates.longitude,
        );
      });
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

  Future<void> _pickAndUploadImage() async {
    final imageFile = await ImagePickerHelper.showImageSourceDialog(context);

    if (imageFile == null) return;

    setState(() {
      _isUploadingPhoto = true;
      _selectedImage = imageFile;
    });

    try {
      final imageUrl = await _supabaseService.uploadProfileImage(
        imageFile,
        widget.user.uid,
      );

      if (imageUrl != null) {
        await _userService.updateUserData({
          'profileImageUrl': imageUrl,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto de perfil actualizada'),
              backgroundColor: Color(0xFF06A77D),
            ),
          );
        }
      } else {
        throw Exception('Error al subir imagen');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: const Color(0xFFE63946),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPhoto = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      Map<String, dynamic> updateData = {
        'fullName': _fullNameController.text.trim(),
      };

      if (_phoneController.text.isNotEmpty) {
        updateData['phone'] = _phoneController.text.trim();
      }

      if (widget.user.role == UserRole.patient) {
        if (_addressController.text.isNotEmpty) {
          updateData['address'] = _addressController.text.trim();
        }
      } else {
        // Datos profesionales para enfermeras
        if (_specialtyController.text.isNotEmpty) {
          updateData['specialty'] = _specialtyController.text.trim();
        }
        if (_experienceController.text.isNotEmpty) {
          updateData['experience'] = _experienceController.text.trim();
        }
        if (_descriptionController.text.isNotEmpty) {
          updateData['description'] = _descriptionController.text.trim();
        }
        if (_priceController.text.isNotEmpty) {
          updateData['pricePerHour'] = double.tryParse(_priceController.text);
        }

        // ✅ Guardar ubicación usando GeoPoint nativo de Firestore
        if (_selectedLocation != null) {
          updateData['location'] = _selectedLocation; // Ya es GeoPoint nativo
          updateData['locationAddress'] = _addressController.text.trim();
        }
      }

      await _userService.updateUserData(updateData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perfil actualizado correctamente'),
            backgroundColor: Color(0xFF06A77D),
          ),
        );

        setState(() => _isLoading = false);

        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar: ${e.toString()}'),
            backgroundColor: const Color(0xFFE63946),
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFE63946),
            ),
            child: const Text('Cerrar Sesión'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const AuthScreen()),
            (route) => false,
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al cerrar sesión: ${e.toString()}'),
              backgroundColor: const Color(0xFFE63946),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNurse = widget.user.role == UserRole.nurse;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        title: const Text('Editar Perfil'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar Sesión',
            onPressed: _logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFE5E7EB),
                            width: 4,
                          ),
                        ),
                        child: _isUploadingPhoto
                            ? const CircularProgressIndicator()
                            : ClipOval(
                                child: _selectedImage != null
                                    ? Image.file(_selectedImage!,
                                        fit: BoxFit.cover)
                                    : widget.user.profileImageUrl != null
                                        ? CachedNetworkImage(
                                            imageUrl:
                                                widget.user.profileImageUrl!,
                                            fit: BoxFit.cover,
                                            placeholder: (context, url) =>
                                                const CircularProgressIndicator(),
                                            errorWidget:
                                                (context, url, error) =>
                                                    _buildAvatarPlaceholder(),
                                          )
                                        : _buildAvatarPlaceholder(),
                              ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF2C5F8D),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.camera_alt, size: 20),
                            color: Colors.white,
                            onPressed:
                                _isUploadingPhoto ? null : _pickAndUploadImage,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.user.fullName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.user.email,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Información Básica'),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _fullNameController,
                      label: 'Nombre Completo',
                      icon: Icons.person_outline,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Campo requerido';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _phoneController,
                      label: 'Teléfono',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value != null &&
                            value.isNotEmpty &&
                            value.length < 10) {
                          return 'Teléfono inválido';
                        }
                        return null;
                      },
                    ),
                    if (!isNurse) ...[
                      const SizedBox(height: 16),
                      _buildLocationField('Dirección'),
                    ],
                    if (isNurse) ...[
                      const SizedBox(height: 32),
                      _buildSectionTitle('Información Profesional'),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _specialtyController,
                        label: 'Especialidad',
                        icon: Icons.medical_services_outlined,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Campo requerido para enfermeras';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _experienceController,
                        label: 'Experiencia (ej: 5 años)',
                        icon: Icons.work_outline,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _descriptionController,
                        label: 'Descripción Profesional',
                        icon: Icons.description_outlined,
                        maxLines: 4,
                        hint:
                            'Cuéntale a los pacientes sobre tu experiencia...',
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _priceController,
                        label: 'Precio por Hora (MXN)',
                        icon: Icons.attach_money,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value != null && value.isNotEmpty) {
                            if (double.tryParse(value) == null) {
                              return 'Ingresa un número válido';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 32),
                      _buildSectionTitle('Ubicación de Servicio'),
                      const SizedBox(height: 12),
                      _buildLocationField(
                          'Ubicación donde ofreces tus servicios'),
                      const SizedBox(height: 32),
                      _buildSectionTitle('Certificaciones'),
                      const SizedBox(height: 12),
                      _buildCertificationsSection(),
                    ],
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveProfile,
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
                                'Guardar Cambios',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: OutlinedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout),
                        label: const Text('Cerrar Sesión'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE63946),
                          side: const BorderSide(color: Color(0xFFE63946)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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

  Widget _buildLocationField(String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _addressController,
          readOnly: true,
          onTap: _handleLocationSelection,
          style: const TextStyle(fontSize: 16, color: Color(0xFF1A1A1A)),
          decoration: InputDecoration(
            hintText: 'Selecciona tu ubicación',
            hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
            prefixIcon: const Icon(Icons.location_on_outlined,
                color: Color(0xFF6B7280)),
            suffixIcon: const Icon(Icons.arrow_forward_ios,
                size: 16, color: Color(0xFF6B7280)),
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
        ),
      ],
    );
  }

  Widget _buildAvatarPlaceholder() {
    return Container(
      color: const Color(0xFFF8FAFB),
      child: const Center(
        child: Icon(Icons.person, size: 60, color: Color(0xFF9CA3AF)),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Color(0xFF1A1A1A),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(fontSize: 16, color: Color(0xFF1A1A1A)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
            prefixIcon: Icon(icon, color: const Color(0xFF6B7280)),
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
        ),
      ],
    );
  }

  Widget _buildCertificationsSection() {
    final certifications = widget.user.certifications ?? [];

    return Column(
      children: [
        if (certifications.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: const Column(
              children: [
                Icon(Icons.workspace_premium_outlined,
                    size: 48, color: Color(0xFF9CA3AF)),
                SizedBox(height: 12),
                Text(
                  'Sin certificaciones',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Sube tus certificados para mayor confianza',
                  style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...certifications.map((cert) => _buildCertificationItem(cert)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            final file = await _supabaseService.pickImageFromGallery();
            if (file != null) {
              final url = await _supabaseService.uploadCertification(
                  file, widget.user.uid);
              if (url != null) {
                await _userService.addCertification(url);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Certificación agregada'),
                      backgroundColor: Color(0xFF06A77D),
                    ),
                  );
                }
              }
            }
          },
          icon: const Icon(Icons.add),
          label: const Text('Agregar Certificación'),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF2C5F8D),
            side: const BorderSide(color: Color(0xFF2C5F8D)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _buildCertificationItem(String certUrl) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color.fromRGBO(6, 167, 125, 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child:
                const Icon(Icons.verified, color: Color(0xFF06A77D), size: 24),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Certificación',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                Text(
                  'Toca para ver',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.visibility_outlined),
            color: const Color(0xFF2C5F8D),
            tooltip: 'Ver certificación',
            onPressed: () {
              final certs = widget.user.certifications ?? [];
              final currentIndex = certs.indexOf(certUrl);

              if (certs.length > 1) {
                ImageViewerHelper.showImages(
                  context,
                  certs,
                  initialIndex: currentIndex >= 0 ? currentIndex : 0,
                  title: 'Mis Certificaciones',
                );
              } else {
                ImageViewerHelper.showImage(
                  context,
                  certUrl,
                  title: 'Certificación Profesional',
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: const Color(0xFFE63946),
            tooltip: 'Eliminar certificación',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  title: const Text('Eliminar Certificación'),
                  content: const Text(
                      '¿Estás seguro de que quieres eliminar esta certificación?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancelar'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFE63946)),
                      child: const Text('Eliminar'),
                    ),
                  ],
                ),
              );

              if (confirm == true && mounted) {
                try {
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) =>
                        const Center(child: CircularProgressIndicator()),
                  );

                  await _supabaseService.deleteCertification(certUrl);
                  await _userService.removeCertification(certUrl);

                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Certificación eliminada'),
                        backgroundColor: Color(0xFF06A77D),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.toString()}'),
                        backgroundColor: const Color(0xFFE63946),
                      ),
                    );
                  }
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
