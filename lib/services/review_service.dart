//lib/services/review_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vita_nova/models/review_model.dart';

class ReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Crear o actualizar una reseña
  Future<void> submitReview({
    required String nurseId,
    required String bookingId,
    required double rating,
    required String comment,
  }) async {
    final patientId = _auth.currentUser?.uid;
    if (patientId == null) {
      throw Exception('Usuario no autenticado');
    }

    final review = Review(
      id: 'temp_id', // Firestore generará el ID
      patientId: patientId,
      nurseId: nurseId,
      bookingId: bookingId,
      rating: rating,
      comment: comment,
      timestamp: DateTime.now(),
    );

    // Usar una transacción para asegurar la consistencia de los datos
    await _firestore.runTransaction((transaction) async {
      // 1. Añadir la nueva reseña
      final reviewRef = _firestore.collection('reviews').doc();
      transaction.set(reviewRef, review.toMap());

      // 2. Actualizar la información agregada en el perfil de la enfermera
      final nurseRef = _firestore.collection('users').doc(nurseId);
      final nurseSnapshot = await transaction.get(nurseRef);

      if (!nurseSnapshot.exists) {
        throw Exception("La enfermera no existe");
      }

      final currentRating = (nurseSnapshot.data()!['rating'] ?? 0.0) as double;
      final currentReviewCount =
          (nurseSnapshot.data()!['reviewCount'] ?? 0) as int;

      final newReviewCount = currentReviewCount + 1;
      // Fórmula para calcular el nuevo promedio de calificación
      final newRating =
          ((currentRating * currentReviewCount) + rating) / newReviewCount;

      transaction.update(nurseRef, {
        'rating': newRating,
        'reviewCount': newReviewCount,
      });

      // 3. Marcar la reserva como calificada para evitar múltiples reseñas
      final bookingRef = _firestore.collection('bookings').doc(bookingId);
      transaction.update(bookingRef, {'isRated': true});
    });
  }

  // Obtener las reseñas de una enfermera específica
  Stream<List<Review>> getNurseReviews(String nurseId) {
    return _firestore
        .collection('reviews')
        .where('nurseId', isEqualTo: nurseId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) =>
              Review.fromMap(doc.data()! as Map<String, dynamic>, doc.id))
          .toList();
    });
  }

  // Comprobar si una reserva ya ha sido calificada
  Future<bool> hasBookingBeenRated(String bookingId) async {
    final doc = await _firestore.collection('bookings').doc(bookingId).get();
    return doc.exists && (doc.data()?['isRated'] == true);
  }
}
