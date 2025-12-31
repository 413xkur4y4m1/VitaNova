//lib/services/user_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vita_nova/models/models.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Obtener datos del usuario actual
  /// 🔥 VERSIÓN MEJORADA: Con logs detallados para debugging
  Future<UserModel?> getCurrentUserData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('⚠️ getCurrentUserData: No hay usuario autenticado');
        return null;
      }

      print('🔍 getCurrentUserData: Buscando usuario ${user.uid}');

      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (!doc.exists) {
        print('❌ getCurrentUserData: Documento NO existe para ${user.uid}');
        return null;
      }

      print('✅ getCurrentUserData: Documento encontrado');
      print('📄 Datos brutos: ${doc.data()}');

      final userModel = UserModel.fromFirestore(doc);
      print(
          '✅ UserModel creado: ${userModel.fullName} (${userModel.roleDisplayName})');

      return userModel;
    } on FirebaseException catch (e) {
      print('❌ FirebaseException en getCurrentUserData:');
      print('   Código: ${e.code}');
      print('   Mensaje: ${e.message}');
      return null;
    } catch (e, stackTrace) {
      print('❌ Error inesperado en getCurrentUserData: $e');
      print('📍 StackTrace: $stackTrace');
      return null;
    }
  }

  /// Stream del usuario actual
  Stream<UserModel?> getCurrentUserStream() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);

    return _firestore.collection('users').doc(user.uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  /// Actualizar datos del usuario
  Future<void> updateUserData(Map<String, dynamic> data) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('No user logged in');

      await _firestore.collection('users').doc(user.uid).update(data);
    } catch (e) {
      print('Error updating user data: $e');
      rethrow;
    }
  }

  /// Obtener todas las enfermeras
  Stream<List<UserModel>> getNurses({
    String? specialty,
    bool? isAvailable,
    double? maxPrice,
  }) {
    Query query =
        _firestore.collection('users').where('role', isEqualTo: 'nurse');

    if (specialty != null && specialty.isNotEmpty) {
      query = query.where('specialty', isEqualTo: specialty);
    }

    if (isAvailable != null) {
      query = query.where('isAvailable', isEqualTo: isAvailable);
    }

    return query.snapshots().map((snapshot) {
      List<UserModel> nurses =
          snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();

      // Filtrar por precio si es necesario
      if (maxPrice != null) {
        nurses = nurses.where((nurse) {
          return nurse.pricePerHour != null && nurse.pricePerHour! <= maxPrice;
        }).toList();
      }

      // Ordenar por rating
      nurses.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));

      return nurses;
    });
  }

  /// Obtener enfermera por ID
  Future<UserModel?> getNurseById(String nurseId) async {
    try {
      final doc = await _firestore.collection('users').doc(nurseId).get();

      if (!doc.exists) return null;

      return UserModel.fromFirestore(doc);
    } catch (e) {
      print('Error getting nurse: $e');
      return null;
    }
  }

  /// Buscar enfermeras por nombre
  Stream<List<UserModel>> searchNurses(String searchTerm) {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'nurse')
        .snapshots()
        .map((snapshot) {
      List<UserModel> nurses = snapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .where((nurse) =>
              nurse.fullName.toLowerCase().contains(searchTerm.toLowerCase()) ||
              (nurse.specialty
                      ?.toLowerCase()
                      .contains(searchTerm.toLowerCase()) ??
                  false))
          .toList();

      return nurses;
    });
  }

  /// Actualizar disponibilidad de enfermera
  Future<void> updateNurseAvailability(bool isAvailable) async {
    await updateUserData({'isAvailable': isAvailable});
  }

  /// Agregar certificación (URL de Supabase)
  Future<void> addCertification(String certificationUrl) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('No user logged in');

      await _firestore.collection('users').doc(user.uid).update({
        'certifications': FieldValue.arrayUnion([certificationUrl])
      });
    } catch (e) {
      print('Error adding certification: $e');
      rethrow;
    }
  }

  /// Remover certificación
  Future<void> removeCertification(String certificationUrl) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('No user logged in');

      await _firestore.collection('users').doc(user.uid).update({
        'certifications': FieldValue.arrayRemove([certificationUrl])
      });
    } catch (e) {
      print('Error removing certification: $e');
      rethrow;
    }
  }

  /// Obtener usuario por ID
  Future<UserModel?> getUserById(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting user by ID: $e');
      return null;
    }
  }
}
