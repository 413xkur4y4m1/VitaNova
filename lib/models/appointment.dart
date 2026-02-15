class Appointment {
  final String id;
  final String userId;
  final String barberId;
  final String barberName;
  final String barberEmail;
  final String serviceId;
  final String serviceName;
  final int price;
  final DateTime startTime;
  final DateTime endTime;
  final String notes;
  final String status;
  final String? googleEventId;

  const Appointment({
    required this.id,
    required this.userId,
    required this.barberId,
    required this.barberName,
    required this.barberEmail,
    required this.serviceId,
    required this.serviceName,
    required this.price,
    required this.startTime,
    required this.endTime,
    required this.notes,
    required this.status,
    this.googleEventId,
  });

  Appointment copyWith({
    String? googleEventId,
    String? status,
  }) {
    return Appointment(
      id: id,
      userId: userId,
      barberId: barberId,
      barberName: barberName,
      barberEmail: barberEmail,
      serviceId: serviceId,
      serviceName: serviceName,
      price: price,
      startTime: startTime,
      endTime: endTime,
      notes: notes,
      status: status ?? this.status,
      googleEventId: googleEventId ?? this.googleEventId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'barber_id': barberId,
      'barber_name': barberName,
      'barber_email': barberEmail,
      'service_id': serviceId,
      'service_name': serviceName,
      'price': price,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'notes': notes,
      'status': status,
      'google_event_id': googleEventId,
    };
  }

  factory Appointment.fromMap(Map<String, dynamic> map) {
    return Appointment(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      barberId: map['barber_id'] as String? ?? 'barber-1',
      barberName: map['barber_name'] as String? ?? 'Barber',
      barberEmail: map['barber_email'] as String? ?? '',
      serviceId: map['service_id'] as String? ?? '',
      serviceName: map['service_name'] as String? ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      startTime: DateTime.parse(map['start_time'] as String),
      endTime: DateTime.parse(map['end_time'] as String),
      notes: map['notes'] as String? ?? '',
      status: map['status'] as String? ?? 'confirmed',
      googleEventId: map['google_event_id'] as String?,
    );
  }
}
