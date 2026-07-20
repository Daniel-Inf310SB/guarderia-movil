import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ChatbotService {
  // GET /api/v1/reportes/chatbot/historial/
  Future<List<Map<String, dynamic>>> obtenerHistorial(String token) async {
    try {
      final response = await http
          .get(
        Uri.parse(ApiConfig.chatbotHistorial),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // POST /api/v1/reportes/chatbot/mensaje/
  Future<Map<String, dynamic>> enviarMensaje(
      String mensaje, String token) async {
    try {
      final response = await http
          .post(
        Uri.parse(ApiConfig.chatbotMensaje),
        headers: ApiConfig.headersAuth(token),
        body: jsonEncode({'mensaje': mensaje}),
      )
          .timeout(const Duration(seconds: 30)); // IA puede tardar

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'ok': true, 'respuesta': data['respuesta']};
      }
      return {
        'ok': false,
        'error': 'Error del servidor (${response.statusCode})',
      };
    } catch (e) {
      return {
        'ok': false,
        'error': 'No se pudo enviar el mensaje. Verificá tu conexión.',
      };
    }
  }
}