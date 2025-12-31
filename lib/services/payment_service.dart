//lib/services/payment_service.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import 'package:vita_nova/models/booking_models.dart';

class PaymentService {
  // 📝 CLAVES DE PRODUCCIÓN - BETA FUNCIONAL
  // ⚠️ ADVERTENCIA: Estas claves deben moverse a un backend antes de producción final
  static const String _stripePublishableKey =
      'pk_live_51SjtnbFNdbMAdichTLHcEuzbuIYonHA1D91nV1yxpJHgShKZhXH2UXiyjOniy7cX0bzTPfIZwz2kykuPHjWfgpdr0023wcdNbR';

  static const String _stripeSecretKey =
      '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';

  /// Inicializar Stripe con la clave pública
  static Future<void> initializeStripe() async {
    try {
      Stripe.publishableKey = _stripePublishableKey;
      await Stripe.instance.applySettings();
      debugPrint('✅ Stripe inicializado correctamente');
    } catch (e) {
      debugPrint('❌ Error al inicializar Stripe: $e');
      rethrow;
    }
  }

  /// Crear Payment Intent (esto debería estar en un backend en producción)
  static Future<Map<String, dynamic>> _createPaymentIntent(
      String amount, String currency) async {
    try {
      final url = Uri.parse('https://api.stripe.com/v1/payment_intents');
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $_stripeSecretKey',
          'Content-Type': 'application/x-www-form-urlencoded'
        },
        body: {
          'amount': amount, // En centavos
          'currency': currency.toLowerCase(), // Minúsculas (mxn)
          'payment_method_types[]': 'card',
          'description': 'Pago de servicio de enfermería VitaNova',
        },
      );

      debugPrint('📊 Stripe Response Status: ${response.statusCode}');
      debugPrint('📊 Stripe Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Error de Stripe: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error creando Payment Intent: $e');
      rethrow;
    }
  }

  /// Procesar el pago completo
  static Future<bool> processPayment(
      BuildContext context, BookingModel booking) async {
    try {
      // ✅ CORRECCIÓN: Convertir precio a centavos correctamente
      final priceInCents = (booking.price * 100).round();
      debugPrint('💰 Precio en pesos: ${booking.price}');
      debugPrint('💰 Precio en centavos: $priceInCents');

      // Validar monto mínimo de Stripe
      if (priceInCents < 50) {
        throw Exception('El monto mínimo es \$0.50 MXN');
      }

      // 1. Crear Payment Intent
      final paymentIntentData =
          await _createPaymentIntent(priceInCents.toString(), 'mxn');

      final clientSecret = paymentIntentData['client_secret'];

      if (clientSecret == null) {
        throw Exception('No se recibió client_secret de Stripe');
      }

      // 2. Inicializar Payment Sheet con todos los campos requeridos
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'VitaNova',
          style: ThemeMode.light,
          billingDetails: BillingDetails(
            name: booking.patientName,
            address: Address(
              line1: booking.address,
              line2: '', // ✅ Campo requerido
              city: 'Ciudad de México', // ✅ Campo requerido
              state: 'CDMX', // ✅ Campo requerido
              postalCode: '00000', // ✅ Campo requerido
              country: 'MX',
            ),
          ),
        ),
      );

      // 3. Mostrar Payment Sheet
      await Stripe.instance.presentPaymentSheet();

      // 4. Si llegamos aquí, el pago fue exitoso
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ ¡Pago completado con éxito!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }

      debugPrint('✅ Pago procesado exitosamente para booking ${booking.id}');
      return true;
    } on StripeException catch (e) {
      debugPrint('❌ StripeException: ${e.error.localizedMessage}');

      if (context.mounted) {
        String message = 'Pago cancelado';

        // Mensajes específicos según el error
        if (e.error.code == FailureCode.Canceled) {
          message = 'Pago cancelado por el usuario';
        } else if (e.error.code == FailureCode.Failed) {
          message = 'El pago falló. Por favor intenta de nuevo';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ $message'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      return false;
    } catch (e) {
      debugPrint('❌ Error general: $e');

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      return false;
    }
  }
}
