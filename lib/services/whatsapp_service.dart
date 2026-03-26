import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:healthmubarak/core/constants/app_constants.dart';

class WhatsAppService {
  final String _accessToken;
  final String _phoneId;
  final String _version;

  WhatsAppService({
    String? accessToken,
    String? phoneId,
    String? version,
  })  : _accessToken = accessToken ?? AppConstants.waAccessToken,
        _phoneId = phoneId ?? AppConstants.waPhoneId,
        _version = version ?? AppConstants.waVersion;

  Future<void> sendMessage({required String to, required String text}) async {
    // Format phone (remove + if any)
    final formattedPhone = to.replaceFirst('+', '');

    final url =
        Uri.parse('https://graph.facebook.com/$_version/$_phoneId/messages');

    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $_accessToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'messaging_product': 'whatsapp',
        'to': formattedPhone,
        'type': 'text',
        'text': {'body': text},
      }),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception(
          'WhatsApp API Error: ${error['error']['message'] ?? response.body}');
    }
  }

  // Helper for billing reminders
  Future<void> sendBillingReminder({
    required String name,
    required String phone,
    required double balance,
    required String upiId,
    required String upiPhone,
  }) async {
    final message = 'Hello $name,\n'
        'Your total pending amount is ₹${balance.abs().toStringAsFixed(0)}. '
        'Please clear the payment at the earliest.\n\n'
        'UPI: $upiId\n'
        'Phone: $upiPhone';

    await sendMessage(to: phone, text: message);
  }
}
