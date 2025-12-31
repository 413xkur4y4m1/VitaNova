import 'package:flutter/material.dart';
import 'package:vita_nova/models/booking_models.dart';
import 'package:vita_nova/services/payment_service.dart';

class PaymentScreen extends StatefulWidget {
  // ✅ CORRECCIÓN 1: Booking → BookingModel
  final BookingModel booking;

  const PaymentScreen({super.key, required this.booking});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _isProcessing = false;

  Future<void> _handlePayment() async {
    setState(() => _isProcessing = true);

    final success =
        await PaymentService.processPayment(context, widget.booking);

    if (mounted) {
      setState(() => _isProcessing = false);
    }

    if (success) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Realizar Pago'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resumen de la Reserva',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const Divider(height: 30),
                    _buildDetailRow(
                        'Enfermera:', widget.booking.nurseName ?? 'N/A'),
                    // ✅ CORRECCIÓN 2: date → dateTime
                    _buildDetailRow(
                      'Fecha:',
                      widget.booking.dateTime
                          .toLocal()
                          .toString()
                          .split(' ')[0],
                    ),
                    // ✅ CORRECCIÓN 3: time no existe, extraer de dateTime
                    _buildDetailRow(
                      'Hora:',
                      widget.booking.dateTime
                          .toLocal()
                          .toString()
                          .split(' ')[1]
                          .substring(0, 5),
                    ),
                    const Divider(height: 30),
                    // ✅ CORRECCIÓN 4: totalCost → price
                    _buildDetailRow(
                      'Total a Pagar:',
                      '\$${widget.booking.price.toStringAsFixed(2)} MXN',
                      isTotal: true,
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _isProcessing ? null : _handlePayment,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              child: _isProcessing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Pagar Ahora', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, color: Colors.grey)),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 22 : 18,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal ? Theme.of(context).primaryColor : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
