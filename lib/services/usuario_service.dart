import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class UsuarioService {
  // GET /api/v1/usuarios/me/
  Future<Map<String, dynamic>?> getMe(String token) async {
    try {
      final response = await http
          .get(
        Uri.parse(ApiConfig.me),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(ApiConfig.timeout);

      print('>>> getMe status: ${response.statusCode}');
      print('>>> getMe body: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('>>> getMe error: $e');
      return null;
    }
  }

  // GET /api/v1/tutores/mi_dashboard/ — datos completos del tutor
  Future<Map<String, dynamic>?> getMiPerfilTutor(String token) async {
    try {
      final response = await http
          .get(
        Uri.parse(ApiConfig.miPerfil),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(ApiConfig.timeout);

      print('>>> miPerfil status: ${response.statusCode}');
      print('>>> miPerfil body: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('>>> miPerfil error: $e');
      return null;
    }
  }
}