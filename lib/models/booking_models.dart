// lib/models/booking_models.dart
import 'package:cloud_firestore/cloud_firestore.dart';

/// Estado de una reserva
enum BookingStatus {
  pending, // Pendiente de confirmación
  confirmed, // Confirmada por la enfermera
  inProgress, // En curso
  completed, // Completada
  cancelled, // Cancelada
}

/// Tipos de servicio ofrecidos
class ServiceType {
  static const String general = 'Cuidado General';
  static const String geriatric = 'Cuidado Geriátrico';
  static const String pediatric = 'Cuidado Pediátrico';
  static const String postOperative = 'Cuidado Postoperatorio';
  static const String chronic = 'Manejo de Enfermedades Crónicas';
  static const String palliative = 'Cuidados Paliativos';
  static const String rehabilitation = 'Rehabilitación';
  static const String injection = 'Aplicación de Inyecciones';
  static const String wound = 'Curación de Heridas';

  static const List<String> all = [
    general,
    geriatric,
    pediatric,
    postOperative,
    chronic,
    palliative,
    rehabilitation,
    injection,
    wound,
  ];
}

/// Modelo de Reserva/Cita
class BookingModel {
  final String id;
  final String patientId;
  final String patientName;
  final String nurseId;
  final String nurseName;
  final DateTime dateTime;
  final int durationHours;
  final String serviceType;
  final String? notes;
  final String address;
  final double? latitude;
  final double? longitude;
  final double price;
  final BookingStatus status;
  final DateTime createdAt;
  final DateTime? confirmedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;

  BookingModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.nurseId,
    required this.nurseName,
    required this.dateTime,
    required this.durationHours,
    required this.serviceType,
    this.notes,
    required this.address,
    this.latitude,
    this.longitude,
    required this.price,
    required this.status,
    required this.createdAt,
    this.confirmedAt,
    this.completedAt,
    this.cancelledAt,
    this.cancellationReason,
  });

  factory BookingModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return BookingModel(
      id: doc.id,
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? '',
      nurseId: data['nurseId'] ?? '',
      nurseName: data['nurseName'] ?? '',
      dateTime: (data['dateTime'] as Timestamp).toDate(),
      durationHours: data['durationHours'] ?? 1,
      serviceType: data['serviceType'] ?? '',
      notes: data['notes'],
      address: data['address'] ?? '',
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      price: (data['price'] as num).toDouble(),
      status: _statusFromString(data['status'] ?? 'pending'),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      confirmedAt: (data['confirmedAt'] as Timestamp?)?.toDate(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      cancelledAt: (data['cancelledAt'] as Timestamp?)?.toDate(),
      cancellationReason: data['cancellationReason'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'nurseId': nurseId,
      'nurseName': nurseName,
      'dateTime': Timestamp.fromDate(dateTime),
      'durationHours': durationHours,
      'serviceType': serviceType,
      'notes': notes,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'price': price,
      'status': _statusToString(status),
      'createdAt': Timestamp.fromDate(createdAt),
      if (confirmedAt != null) 'confirmedAt': Timestamp.fromDate(confirmedAt!),
      if (completedAt != null) 'completedAt': Timestamp.fromDate(completedAt!),
      if (cancelledAt != null) 'cancelledAt': Timestamp.fromDate(cancelledAt!),
      if (cancellationReason != null) 'cancellationReason': cancellationReason,
    };
  }

  static BookingStatus _statusFromString(String status) {
    switch (status) {
      case 'pending':
        return BookingStatus.pending;
      case 'confirmed':
        return BookingStatus.confirmed;
      case 'inProgress':
        return BookingStatus.inProgress;
      case 'completed':
        return BookingStatus.completed;
      case 'cancelled':
        return BookingStatus.cancelled;
      default:
        return BookingStatus.pending;
    }
  }

  static String _statusToString(BookingStatus status) {
    return status.name;
  }
}
