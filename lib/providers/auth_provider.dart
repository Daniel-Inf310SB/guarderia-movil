import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/usuario_service.dart';
import '../services/notificacion_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService         = AuthService();
  final UsuarioService _usuarioService   = UsuarioService();
  final NotificacionService notificacionService = NotificacionService();

  Map<String, dynamic>? _usuario;
  String? _token;
  bool _cargando = false;
  String? _error;

  Map<String, dynamic>? get usuario => _usuario;
  String? get token => _token;
  bool get cargando => _cargando;
  String? get error => _error;
  bool get isLoggedIn => _token != null;
  String? get rol => _usuario?['rol_nombre'];
  int? get idUsuario => _usuario?['id_usuario'];

  Future<void> inicializar() async {
    _cargando = true;
    notifyListeners();

    final loggedIn = await _authService.isLoggedIn();
    if (loggedIn) {
      _token   = await _authService.getAccessToken();
      _usuario = await _authService.getUsuarioGuardado();
      // Iniciar polling si hay sesión activa
      if (_token != null) {
        notificacionService.iniciarPolling(_token!);
      }
    }

    _cargando = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    _cargando = true;
    _error    = null;
    notifyListeners();

    try {
      final result = await _authService.login(email, password);

      if (result['success'] == true) {
        _usuario = result['usuario'];
        _token   = await _authService.getAccessToken();
        // Iniciar polling al hacer login
        notificacionService.iniciarPolling(_token!);
      } else {
        _error = result['message'];
      }

      _cargando = false;
      notifyListeners();
      return result;
    } catch (e) {
      debugPrint('Error en login: $e');
      _error = 'Ocurrió un error inesperado. Intentá de nuevo.';
      _cargando = false;
      notifyListeners();
      return {'success': false, 'message': _error};
    }
  }

  Future<Map<String, dynamic>> verificarBloqueo() async {
    return await _authService.verificarBloqueo();
  }

  Future<void> logout() async {
    // Detener polling al cerrar sesión
    notificacionService.detenerPolling();
    await _authService.logout();
    _usuario = null;
    _token   = null;
    _error   = null;
    notifyListeners();
  }

  void limpiarError() {
    _error = null;
    notifyListeners();
  }
}