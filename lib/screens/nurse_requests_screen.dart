import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vita_nova/models/booking_models.dart';

class NurseRequestsScreen extends StatefulWidget {
  const NurseRequestsScreen({super.key});

  @override
  State<NurseRequestsScreen> createState() => _NurseRequestsScreenState();
}

class _NurseRequestsScreenState extends State<NurseRequestsScreen> {
  final String? nurseId = FirebaseAuth.instance.currentUser?.uid;

  Future<void> _updateBookingStatus(String bookingId, String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .update({'status': status});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reserva $status')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al actualizar la reserva: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (nurseId == null) {
      return const Center(child: Text("No estás autenticado."));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Solicitudes de Servicio'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('nurseId', isEqualTo: nurseId)
            .where('status', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('No tienes solicitudes pendientes.'),
            );
          }

          final bookings = snapshot.data!.docs
              .map((doc) => BookingModel.fromFirestore(doc))
              .toList();

          return ListView.builder(
            itemCount: bookings.length,
            itemBuilder: (context, index) {
              final booking = bookings[index];
              return Card(
                margin: const EdgeInsets.all(10),
                child: ListTile(
                  title: Text('Paciente: ${booking.patientName}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ✅ CORRECCIÓN: date → dateTime
                      Text(
                          'Fecha: ${booking.dateTime.toLocal().toString().split(' ')[0]}'),
                      Text('Dirección: ${booking.address}'),
                      Text('Servicio: ${booking.serviceType}'),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        // ✅ CORRECCIÓN: bookingId → id
                        onPressed: () =>
                            _updateBookingStatus(booking.id, 'confirmed'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        // ✅ CORRECCIÓN: bookingId → id
                        onPressed: () =>
                            _updateBookingStatus(booking.id, 'rejected'),
                      ),
                      // ✅ CORRECCIÓN: ImageViewerWidget eliminado (no existe)
                      // Si necesitas mostrar imagen del paciente, agrega lógica aquí
                      IconButton(
                        icon: const Icon(Icons.person, color: Colors.blue),
                        onPressed: () {
                          // TODO: Implementar vista de perfil del paciente
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Vista de perfil en desarrollo')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
