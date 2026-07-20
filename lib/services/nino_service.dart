import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class NinoService {
  // GET /api/v1/ninos/{id}/
  // Retorna: id_nino, nombre, edad, foto, info_medica, tutores
  Future<Map<String, dynamic>?> getNino(int idNino, String token) async {
    try {
      final response = await http
          .get(
        Uri.parse(ApiConfig.nino(idNino)),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}