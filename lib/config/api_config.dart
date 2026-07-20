class ApiConfig {
  static const String _host = '10.0.2.2:8000';
  static const String baseUrl = 'http://$_host/api/v1';

  static const String login       = '$baseUrl/usuarios/login/';
  static const String me          = '$baseUrl/usuarios/me/';

  static const String miDashboard = '$baseUrl/tutores/mi_dashboard/';
  static const String miPerfil    = '$baseUrl/tutores/mi-perfil/';

  static String tutorNinos(int idTutor) => '$baseUrl/tutores/$idTutor/ninos/';
  static String nino(int idNino)        => '$baseUrl/ninos/$idNino/';

  // ── Sprint 2 ───────────────────────────────────────────
  static String serviciosNino(int idNino) =>
      '$baseUrl/servicios/servicios/?nino=$idNino';
  static String pagosNino(int idNino) =>
      '$baseUrl/servicios/pagos/?nino=$idNino';
  static String alimentacionNino(int idNino) =>
      '$baseUrl/salud/alimentacion/?nino=$idNino';
  static String saludNino(int idNino) =>
      '$baseUrl/salud/registros/?nino=$idNino';
  static String medicacionNino(int idNino) =>
      '$baseUrl/salud/medicacion/?nino=$idNino';
  static const String notificaciones =
      '$baseUrl/comunicacion/notificaciones/';
  static String asistenciaNino(int idNino) =>
      '$baseUrl/asistencia/?nino=$idNino';
  static String camarasNino(int idSala) =>
      '$baseUrl/camaras/?sala=$idSala';
  static const String todasCamaras = '$baseUrl/camaras/';
  static const String mensajes = '$baseUrl/comunicacion/mensajes/';
  static String conversacion(int conId) =>
      '$baseUrl/comunicacion/mensajes/conversacion/?con=$conId';
  static String reportePagos(int idNino) =>
      '$baseUrl/servicios/pagos/?nino=$idNino';
  static String reporteAlimentacion(int idNino) =>
      '$baseUrl/salud/alimentacion/?nino=$idNino';
  static String reporteSalud(int idNino) =>
      '$baseUrl/salud/registros/?nino=$idNino';
  static String reporteMedicacion(int idNino) =>
      '$baseUrl/salud/medicacion/?nino=$idNino';

  // ── Resumen diario / cierre de sala ─────────────────────
  static String resumenDiario(int idNino, {bool forzar = false}) =>
      forzar
          ? '$baseUrl/reportes/resumen/$idNino/?forzar=true'
          : '$baseUrl/reportes/resumen/$idNino/';
  static const String salas = '$baseUrl/salas/';
  static String cierreDia(int idSala) =>
      '$baseUrl/reportes/cierre-dia/$idSala/';

  static const Duration timeout = Duration(seconds: 15);

  static Map<String, String> headersPublicos() => {
    'Content-Type': 'application/json',
  };

  static Map<String, String> headersAuth(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };
  static const String chatbotMensaje = '$baseUrl/reportes/chatbot/mensaje/';
  static const String chatbotHistorial = '$baseUrl/reportes/chatbot/historial/';
}