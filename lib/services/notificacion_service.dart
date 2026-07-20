import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class NotificacionService {
  Timer? _timer;
  final ValueNotifier<List<dynamic>> notificaciones =
  ValueNotifier<List<dynamic>>([]);
  final ValueNotifier<int> noLeidas = ValueNotifier<int>(0);

  // ── Iniciar polling cada 30 segundos ──────────────────
  void iniciarPolling(String token) {
    _cargar(token);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      _cargar(token);
    });
  }

  void detenerPolling() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _cargar(String token) async {
    try {
      final res = await http
          .get(
        Uri.parse(ApiConfig.notificaciones),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(ApiConfig.timeout);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final lista = data is List ? data : (data['results'] ?? []);
        notificaciones.value = lista;
        noLeidas.value = lista.where((n) => n['leido'] == false).length;
      }
    } catch (e) {
      // silencioso — no interrumpir la app
    }
  }

  Future<void> marcarLeida(int idNotificacion, String token) async {
    try {
      await http
          .patch(
        Uri.parse(
          '${ApiConfig.notificaciones}$idNotificacion/marcar-leido/',
        ),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(ApiConfig.timeout);

      // Actualizar localmente sin esperar al próximo polling
      final lista = List<dynamic>.from(notificaciones.value);
      final idx = lista.indexWhere(
              (n) => n['id_notificacion'] == idNotificacion);
      if (idx != -1) {
        lista[idx] = {...lista[idx], 'leido': true};
        notificaciones.value = lista;
        noLeidas.value = lista.where((n) => n['leido'] == false).length;
      }
    } catch (e) {
      // silencioso
    }
  }

  void dispose() {
    detenerPolling();
    notificaciones.dispose();
    noLeidas.dispose();
  }
}