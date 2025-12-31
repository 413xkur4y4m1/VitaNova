//lib/models/models.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// Enum para definir el rol del usuario
enum UserRole { patient, nurse }

/// Modelo de usuario para la aplicación
class UserModel {
  final String uid;
  final String email;
  final String fullName;
  final UserRole role;
  final String? profileImageUrl;
  final bool isVerified;
  final DateTime createdAt;

  // Ubicación (usando GeoPoint nativo de Firestore)
  final GeoPoint? location;
  final String? locationAddress;

  // Datos específicos de enfermeras
  final String? specialty;
  final String? experience;
  final double? rating;
  final int? reviewCount;
  final List<String>? certifications;
  final String? description;
  final double? pricePerHour;
  final bool? isAvailable;

  // Datos específicos de pacientes
  final String? phone;
  final String? address;

  UserModel({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.role,
    this.profileImageUrl,
    required this.isVerified,
    required this.createdAt,
    this.location,
    this.locationAddress,
    this.specialty,
    this.experience,
    this.rating,
    this.reviewCount,
    this.certifications,
    this.description,
    this.pricePerHour,
    this.isAvailable,
    this.phone,
    this.address,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // Parsear createdAt de forma segura
    DateTime parsedCreatedAt;
    try {
      final createdAtField = data['createdAt'];
      if (createdAtField == null) {
        parsedCreatedAt = DateTime.now();
        print('⚠️ createdAt es null para ${doc.id}, usando DateTime.now()');
      } else if (createdAtField is Timestamp) {
        parsedCreatedAt = createdAtField.toDate();
      } else {
        parsedCreatedAt = DateTime.now();
        print('⚠️ createdAt tiene tipo inesperado: ${createdAtField.runtimeType}');
      }
    } catch (e) {
      print('❌ Error parseando createdAt: $e');
      parsedCreatedAt = DateTime.now();
    }

    // Parsear location - ya es GeoPoint nativo de Firestore
    GeoPoint? parsedLocation;
    try {
      final locationField = data['location'];
      if (locationField != null && locationField is GeoPoint) {
        parsedLocation = locationField;
      }
    } catch (e) {
      print('⚠️ Error parseando location: $e');
    }

    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      fullName: data['fullName'] ?? '',
      role: data['role'] == 'nurse' ? UserRole.nurse : UserRole.patient,
      profileImageUrl: data['profileImageUrl'],
      isVerified: data['isVerified'] ?? false,
      createdAt: parsedCreatedAt,
      location: parsedLocation,
      locationAddress: data['locationAddress'],
      specialty: data['specialty'],
      experience: data['experience'],
      rating: (data['rating'] as num?)?.toDouble(),
      reviewCount: data['reviewCount'],
      certifications: data['certifications'] != null
          ? List<String>.from(data['certifications'])
          : null,
      description: data['description'],
      pricePerHour: (data['pricePerHour'] as num?)?.toDouble(),
      isAvailable: data['isAvailable'],
      phone: data['phone'],
      address: data['address'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'fullName': fullName,
      'role': role == UserRole.nurse ? 'nurse' : 'patient',
      'profileImageUrl': profileImageUrl,
      'isVerified': isVerified,
      'createdAt': Timestamp.fromDate(createdAt),
      if (location != null) 'location': location, // GeoPoint nativo
      if (locationAddress != null) 'locationAddress': locationAddress,
      if (specialty != null) 'specialty': specialty,
      if (experience != null) 'experience': experience,
      if (rating != null) 'rating': rating,
      if (reviewCount != null) 'reviewCount': reviewCount,
      if (certifications != null) 'certifications': certifications,
      if (description != null) 'description': description,
      if (pricePerHour != null) 'pricePerHour': pricePerHour,
      if (isAvailable != null) 'isAvailable': isAvailable,
      if (phone != null) 'phone': phone,
      if (address != null) 'address': address,
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? fullName,
    UserRole? role,
    String? profileImageUrl,
    bool? isVerified,
    DateTime? createdAt,
    GeoPoint? location,
    String? locationAddress,
    String? specialty,
    String? experience,
    double? rating,
    int? reviewCount,
    List<String>? certifications,
    String? description,
    double? pricePerHour,
    bool? isAvailable,
    String? phone,
    String? address,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      location: location ?? this.location,
      locationAddress: locationAddress ?? this.locationAddress,
      specialty: specialty ?? this.specialty,
      experience: experience ?? this.experience,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      certifications: certifications ?? this.certifications,
      description: description ?? this.description,
      pricePerHour: pricePerHour ?? this.pricePerHour,
      isAvailable: isAvailable ?? this.isAvailable,
      phone: phone ?? this.phone,
      address: address ?? this.address,
    );
  }

  bool get isNurse => role == UserRole.nurse;
  bool get isPatient => role == UserRole.patient;
  String get roleDisplayName => role == UserRole.nurse ? 'Enfermera' : 'Paciente';
  bool get hasLocation => location != null;
}