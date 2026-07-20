import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ResumenService {
  // GET /api/v1/reportes/resumen/{id_nino}/
  // Retorna resumen diario generado por IA (o el ya guardado).
  Future<Map<String, dynamic>> getResumenDiario(
      int idNino, String token, {bool forzar = false}) async {
    try {
      final response = await http
          .get(
        Uri.parse(ApiConfig.resumenDiario(idNino, forzar: forzar)),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        String texto = '';
        if (data is Map<String, dynamic>) {
          texto = data['resumen'] ??
              data['resumen_texto'] ??
              data['texto'] ??
              data['contenido'] ??
              '';
        } else if (data is String) {
          texto = data;
        }

        return {
          'ok': true,
          'resumen': texto,
          'asistio': data is Map ? data['asistio'] : null,
          'fecha': (data is Map) ? data['fecha'] : null,
          'raw': data,
        };
      }

      return {
        'ok': false,
        'error': 'Error del servidor (${response.statusCode})',
      };
    } catch (e) {
      return {
        'ok': false,
        'error': 'No se pudo generar el resumen. Verificá tu conexión.',
      };
    }
  }

  // POST /api/v1/reportes/cierre-dia/{id_sala}/
  // Genera/guarda el resumen de todos los niños de una sala (asistieron o no).
  Future<Map<String, dynamic>> cerrarDiaSala(
      int idSala, String token, {bool forzar = false}) async {
    try {
      final response = await http
          .post(
        Uri.parse(ApiConfig.cierreDia(idSala)),
        headers: ApiConfig.headersAuth(token),
        body: jsonEncode({'forzar': forzar}),
      )
          .timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'ok': true, ...data};
      }
      return {
        'ok': false,
        'error': 'Error del servidor (${response.statusCode})',
      };
    } catch (e) {
      return {
        'ok': false,
        'error': 'No se pudo cerrar el día. Verificá tu conexión.',
      };
    }
  }
}