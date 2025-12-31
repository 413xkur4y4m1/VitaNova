//lib/services/booking_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vita_nova/models/booking_models.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Crear una nueva reserva
  Future<String?> createBooking({
    required String nurseId,
    required String nurseName,
    required String patientName,
    required DateTime dateTime,
    required int durationHours,
    required String serviceType,
    required String address,
    double? latitude,
    double? longitude,
    required double price,
    String? notes,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Crear documento de reserva
      final docRef = await _firestore.collection('bookings').add({
        'patientId': user.uid,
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
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Reserva creada: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      print('❌ Error creating booking: $e');
      return null;
    }
  }

  /// Obtener reservas del paciente actual
  Stream<List<BookingModel>> getPatientBookings({BookingStatus? status}) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    Query query = _firestore
        .collection('bookings')
        .where('patientId', isEqualTo: user.uid);

    if (status != null) {
      query = query.where('status', isEqualTo: _statusToString(status));
    }

    return query.orderBy('dateTime', descending: true).snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => BookingModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Obtener reservas de la enfermera actual
  Stream<List<BookingModel>> getNurseBookings({BookingStatus? status}) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    Query query =
        _firestore.collection('bookings').where('nurseId', isEqualTo: user.uid);

    if (status != null) {
      query = query.where('status', isEqualTo: _statusToString(status));
    }

    return query.orderBy('dateTime', descending: false).snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => BookingModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Obtener una reserva específica
  Future<BookingModel?> getBooking(String bookingId) async {
    try {
      final doc = await _firestore.collection('bookings').doc(bookingId).get();

      if (!doc.exists) return null;

      return BookingModel.fromFirestore(doc);
    } catch (e) {
      print('❌ Error getting booking: $e');
      return null;
    }
  }

  /// Confirmar reserva (por enfermera)
  Future<bool> confirmBooking(String bookingId) async {
    try {
      await _firestore.collection('bookings').doc(bookingId).update({
        'status': 'confirmed',
        'confirmedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Reserva confirmada: $bookingId');
      return true;
    } catch (e) {
      print('❌ Error confirming booking: $e');
      return false;
    }
  }

  /// Marcar reserva como en curso
  Future<bool> startBooking(String bookingId) async {
    try {
      await _firestore.collection('bookings').doc(bookingId).update({
        'status': 'inProgress',
      });

      print('✅ Reserva iniciada: $bookingId');
      return true;
    } catch (e) {
      print('❌ Error starting booking: $e');
      return false;
    }
  }

  /// Completar reserva
  Future<bool> completeBooking(String bookingId) async {
    try {
      await _firestore.collection('bookings').doc(bookingId).update({
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Reserva completada: $bookingId');
      return true;
    } catch (e) {
      print('❌ Error completing booking: $e');
      return false;
    }
  }

  /// Cancelar reserva
  Future<bool> cancelBooking(String bookingId, String reason) async {
    try {
      await _firestore.collection('bookings').doc(bookingId).update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancellationReason': reason,
      });

      print('✅ Reserva cancelada: $bookingId');
      return true;
    } catch (e) {
      print('❌ Error cancelling booking: $e');
      return false;
    }
  }

  /// Verificar si una reserva ya ha sido calificada
  Future<bool> isBookingRated(String bookingId) async {
    try {
      final reviewSnapshot = await _firestore
          .collection('reviews')
          .where('bookingId', isEqualTo: bookingId)
          .limit(1)
          .get();

      return reviewSnapshot.docs.isNotEmpty;
    } catch (e) {
      print('❌ Error checking if booking is rated: $e');
      return false;
    }
  }

  /// Obtener próximas citas (hoy y futuro)
  Stream<List<BookingModel>> getUpcomingBookings({required bool isNurse}) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    Query query = _firestore
        .collection('bookings')
        .where(isNurse ? 'nurseId' : 'patientId', isEqualTo: user.uid)
        .where('dateTime', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
        .where('status', whereIn: ['pending', 'confirmed', 'inProgress']);

    return query.orderBy('dateTime').snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => BookingModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Obtener historial de citas completadas
  Stream<List<BookingModel>> getBookingHistory({required bool isNurse}) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    Query query = _firestore
        .collection('bookings')
        .where(isNurse ? 'nurseId' : 'patientId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'completed');

    return query
        .orderBy('completedAt', descending: true)
        .limit(20)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BookingModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Verificar disponibilidad de enfermera
  Future<bool> checkNurseAvailability({
    required String nurseId,
    required DateTime dateTime,
    required int durationHours,
  }) async {
    try {
      final endTime = dateTime.add(Duration(hours: durationHours));

      // Buscar reservas que se solapen
      final snapshot = await _firestore
          .collection('bookings')
          .where('nurseId', isEqualTo: nurseId)
          .where('status', whereIn: ['pending', 'confirmed', 'inProgress'])
          .where('dateTime',
              isGreaterThanOrEqualTo:
                  Timestamp.fromDate(dateTime.subtract(Duration(hours: 8))))
          .where('dateTime',
              isLessThanOrEqualTo:
                  Timestamp.fromDate(dateTime.add(Duration(hours: 8))))
          .get();

      // Verificar si hay conflictos
      for (var doc in snapshot.docs) {
        final booking = BookingModel.fromFirestore(doc);
        final bookingEnd =
            booking.dateTime.add(Duration(hours: booking.durationHours));

        // Verificar solapamiento
        if (dateTime.isBefore(bookingEnd) &&
            endTime.isAfter(booking.dateTime)) {
          return false; // Hay conflicto
        }
      }

      return true; // Disponible
    } catch (e) {
      print('❌ Error checking availability: $e');
      return false;
    }
  }

  /// Obtener estadísticas de reservas
  Future<Map<String, int>> getBookingStats({required bool isNurse}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return {};

      final field = isNurse ? 'nurseId' : 'patientId';
      final snapshot = await _firestore
          .collection('bookings')
          .where(field, isEqualTo: user.uid)
          .get();

      int total = snapshot.docs.length;
      int pending = 0;
      int confirmed = 0;
      int completed = 0;
      int cancelled = 0;

      for (var doc in snapshot.docs) {
        final status = doc['status'];
        switch (status) {
          case 'pending':
            pending++;
            break;
          case 'confirmed':
            confirmed++;
            break;
          case 'completed':
            completed++;
            break;
          case 'cancelled':
            cancelled++;
            break;
        }
      }

      return {
        'total': total,
        'pending': pending,
        'confirmed': confirmed,
        'completed': completed,
        'cancelled': cancelled,
      };
    } catch (e) {
      print('❌ Error getting stats: $e');
      return {};
    }
  }

  /// Convertir estado a string
  String _statusToString(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return 'pending';
      case BookingStatus.confirmed:
        return 'confirmed';
      case BookingStatus.inProgress:
        return 'inProgress';
      case BookingStatus.completed:
        return 'completed';
      case BookingStatus.cancelled:
        return 'cancelled';
    }
  }
}
