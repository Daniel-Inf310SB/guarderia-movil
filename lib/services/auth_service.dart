import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class AuthService {
  final _storage = const FlutterSecureStorage();

  static const int _maxIntentos = 3;
  static const int _minutosBloqueado = 5;

  // ── Verificar bloqueo ──────────────────────────────────
  Future<Map<String, dynamic>> verificarBloqueo() async {
    final intentosStr = await _storage.read(key: 'login_intentos');
    final bloqueadoStr = await _storage.read(key: 'login_bloqueado_hasta');
    final intentos = int.tryParse(intentosStr ?? '0') ?? 0;

    if (bloqueadoStr != null) {
      final bloqueadoHasta = DateTime.tryParse(bloqueadoStr);
      if (bloqueadoHasta != null &&
          DateTime.now().isBefore(bloqueadoHasta)) {
        final restante = bloqueadoHasta.difference(DateTime.now());
        final minutos = restante.inMinutes;
        final segundos = restante.inSeconds % 60;
        return {
          'bloqueado': true,
          'mensaje':
          'Demasiados intentos fallidos. Esperá $minutos:${segundos.toString().padLeft(2, '0')} minutos.',
          'segundosRestantes': restante.inSeconds,
        };
      } else {
        await _resetearIntentos();
      }
    }

    return {
      'bloqueado': false,
      'intentos': intentos,
    };
  }

  Future<void> _incrementarIntentos() async {
    final intentosStr = await _storage.read(key: 'login_intentos');
    final intentos = (int.tryParse(intentosStr ?? '0') ?? 0) + 1;
    await _storage.write(
        key: 'login_intentos', value: intentos.toString());

    if (intentos >= _maxIntentos) {
      final bloqueadoHasta = DateTime.now()
          .add(Duration(minutes: _minutosBloqueado))
          .toIso8601String();
      await _storage.write(
          key: 'login_bloqueado_hasta', value: bloqueadoHasta);
    }
  }

  Future<void> _resetearIntentos() async {
    await _storage.delete(key: 'login_intentos');
    await _storage.delete(key: 'login_bloqueado_hasta');
  }

  // ── Login ──────────────────────────────────────────────
  Future<Map<String, dynamic>> login(String email, String password) async {
    final bloqueo = await verificarBloqueo();
    if (bloqueo['bloqueado'] == true) {
      return {
        'success': false,
        'message': bloqueo['mensaje'],
        'bloqueado': true,
        'segundosRestantes': bloqueo['segundosRestantes'],
      };
    }

    try {
      final response = await http
          .post(
        Uri.parse(ApiConfig.login),
        headers: ApiConfig.headersPublicos(),
        body: jsonEncode({'email': email, 'password': password}),
      )
          .timeout(ApiConfig.timeout);

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        await _resetearIntentos();
        await _storage.write(key: 'access_token', value: data['access']);
        await _storage.write(key: 'refresh_token', value: data['refresh']);
        await _storage.write(
          key: 'usuario',
          value: jsonEncode(data['usuario']),
        );

        return {'success': true, 'usuario': data['usuario']};
      }

      await _incrementarIntentos();

      final bloqueoActualizado = await verificarBloqueo();
      final intentosStr = await _storage.read(key: 'login_intentos');
      final intentos = int.tryParse(intentosStr ?? '0') ?? 0;
      final restantes = _maxIntentos - intentos;

      if (bloqueoActualizado['bloqueado'] == true) {
        return {
          'success': false,
          'message': bloqueoActualizado['mensaje'],
          'bloqueado': true,
          'segundosRestantes': bloqueoActualizado['segundosRestantes'],
        };
      }

      return {
        'success': false,
        'message': restantes > 0
            ? 'Credenciales incorrectas. Te quedan $restantes ${restantes == 1 ? 'intento' : 'intentos'}.'
            : data['detail'] ?? 'Error al iniciar sesión.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'No se pudo conectar al servidor.',
      };
    }
  }

  // ── Logout ─────────────────────────────────────────────
  Future<void> logout() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
    await _storage.delete(key: 'usuario');
  }

  Future<String?> getAccessToken() async {
    return await _storage.read(key: 'access_token');
  }

  Future<Map<String, dynamic>?> getUsuarioGuardado() async {
    final data = await _storage.read(key: 'usuario');
    if (data == null) return null;
    return jsonDecode(data);
  }

  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: 'access_token');
    return token != null;
  }
}