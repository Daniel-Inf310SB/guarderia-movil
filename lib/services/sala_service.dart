import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class SalaService {
  // GET /api/v1/salas/
  Future<List<Map<String, dynamic>>> getSalas(String token) async {
    try {
      final response = await http
          .get(Uri.parse(ApiConfig.salas), headers: ApiConfig.headersAuth(token))
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Por si viene paginado ({"results": [...]}) o como lista directa
        final lista = (data is Map && data.containsKey('results'))
            ? data['results']
            : data;
        return List<Map<String, dynamic>>.from(lista);
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}