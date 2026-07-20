import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class TutorService {
  // Flujo completo: me → buscar → ninos
  Future<Map<String, dynamic>?> getMiDashboard(String token) async {
    try {
      // Paso 1: obtener nombre del usuario
      print('>>> Paso 1: GET /usuarios/me/');
      final meResponse = await http
          .get(
        Uri.parse(ApiConfig.me),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(ApiConfig.timeout);

      print('>>> me status: ${meResponse.statusCode}');
      print('>>> me body: ${meResponse.body}');

      if (meResponse.statusCode != 200) return null;

      final meData = jsonDecode(meResponse.body);
      final nombre = meData['nombre'] ?? '';

      // Paso 2: buscar tutor por nombre
      print('>>> Paso 2: GET /tutores/buscar/?q=$nombre');
      final buscarUrl = Uri.parse(
        '${ApiConfig.baseUrl}/tutores/buscar/',
      ).replace(queryParameters: {'q': nombre});

      final buscarResponse = await http
          .get(buscarUrl, headers: ApiConfig.headersAuth(token))
          .timeout(ApiConfig.timeout);

      print('>>> buscar status: ${buscarResponse.statusCode}');
      print('>>> buscar body: ${buscarResponse.body}');

      if (buscarResponse.statusCode != 200) return null;

      final lista = jsonDecode(buscarResponse.body) as List;
      if (lista.isEmpty) return null;

      final tutor = lista[0];
      final idTutor = tutor['id_tutor'];

      // Paso 3: obtener niños del tutor
      print('>>> Paso 3: GET /tutores/$idTutor/ninos/');
      final ninosResponse = await http
          .get(
        Uri.parse(ApiConfig.tutorNinos(idTutor)),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(ApiConfig.timeout);

      print('>>> ninos status: ${ninosResponse.statusCode}');
      print('>>> ninos body: ${ninosResponse.body}');

      if (ninosResponse.statusCode != 200) return null;

      final ninos = jsonDecode(ninosResponse.body) as List;

      return {
        'tutor': tutor,
        'ninos': ninos,
      };
    } catch (e) {
      print('>>> getMiDashboard error: $e');
      return null;
    }
  }
}