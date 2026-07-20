import 'package:flutter/material.dart';
import '../services/tutor_service.dart';
import '../services/nino_service.dart';

class NinoProvider extends ChangeNotifier {
  final TutorService _tutorService = TutorService();
  final NinoService _ninoService = NinoService();

  List<dynamic> _ninos = [];
  Map<String, dynamic>? _ninoSeleccionado;
  Map<String, dynamic>? _tutor;
  bool _cargando = false;
  String? _error;

  List<dynamic> get ninos => _ninos;
  Map<String, dynamic>? get ninoSeleccionado => _ninoSeleccionado;
  Map<String, dynamic>? get tutor => _tutor;
  bool get cargando => _cargando;
  String? get error => _error;

  Future<void> cargarNinos(int idUsuario, String token) async {
    _cargando = true;
    _error = null;
    notifyListeners();

    final dashboard = await _tutorService.getMiDashboard(token);

    if (dashboard == null) {
      _error = 'No se pudo cargar la información.';
      _cargando = false;
      notifyListeners();
      return;
    }

    _tutor = dashboard['tutor'];
    final ninos = dashboard['ninos'] as List;

    if (ninos.isNotEmpty) {
      _ninos = ninos;
      _error = null;
    } else {
      _error = 'No se encontraron niños registrados.';
    }

    _cargando = false;
    notifyListeners();
  }

  Future<void> cargarNinoPorId(int idNino, String token) async {
    _cargando = true;
    _error = null;
    notifyListeners();

    // Primero busca en la lista ya cargada en memoria (evita llamada extra a la API)
    final enMemoria = _ninos
        .cast<Map<String, dynamic>>()
        .where((n) => n['id_nino'] == idNino)
        .toList();

    if (enMemoria.isNotEmpty) {
      _ninoSeleccionado = enMemoria.first;
      _cargando = false;
      notifyListeners();
      return;
    }

    // Si no está en memoria, lo busca directamente en la API
    final data = await _ninoService.getNino(idNino, token);
    _ninoSeleccionado = data;

    if (data == null) {
      _error = 'No se pudo cargar el perfil del niño.';
    }

    _cargando = false;
    notifyListeners();
  }

  void limpiarNinoSeleccionado() {
    _ninoSeleccionado = null;
    notifyListeners();
  }
}