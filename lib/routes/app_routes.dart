import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/tutor/perfil_tutor_screen.dart';
import '../screens/nino/perfil_nino_screen.dart';
import '../screens/nino/info_medica_screen.dart';
import '../screens/nino/servicios_screen.dart';
import '../screens/nino/alimentacion_screen.dart';
import '../screens/nino/salud_screen.dart';
import '../screens/nino/asistencia_screen.dart';
import '../screens/chatbot/chatbot_screen.dart';
import '../screens/nino/pago_screen.dart';
import '../screens/camaras/camara_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/reportes/reporte_screen.dart';
import '../screens/home/home_maestra_screen.dart';




class AppRoutes {
  static const String login       = '/login';
  static const String home        = '/home';
  static const String perfilTutor = '/perfil-tutor';
  static const String perfilNino  = '/perfil-nino';
  static const String infoMedica  = '/info-medica';
  static const String servicios      = '/servicios';
  static const String alimentacion   = '/alimentacion';
  static const String salud          = '/salud';
  static const String asistencia = '/asistencia';
  static const String chatbot = '/chatbot';
  static const String pago = '/pago';
  static const String camara = '/camara';
  static const String chat = '/chat';
  static const String reportes = '/reportes';
  static const String homeMaestra = '/home-maestra';



  static GoRouter getRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: login,
      redirect: (context, state) {
        final loggedIn = authProvider.isLoggedIn;
        final enLogin  = state.matchedLocation == login;

        if (!loggedIn && !enLogin) return login;
        if (loggedIn && enLogin) {
          return authProvider.rol == 'Maestra' ? homeMaestra : home;
        }
        return null;
      
      },
      routes: [
        GoRoute(
          path: login,
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: home,
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: perfilTutor,
          builder: (context, state) => const PerfilTutorScreen(),
        ),
        GoRoute(
          path: perfilNino,
          builder: (context, state) {
            final idNino = int.parse(state.extra as String);
            return PerfilNinoScreen(idNino: idNino);
          },
        ),
        GoRoute(
          path: infoMedica,
          builder: (context, state) {
            final nino = state.extra as Map<String, dynamic>;
            return InfoMedicaScreen(nino: nino);
          },
        ),
        GoRoute(
          path: AppRoutes.servicios,
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return ServiciosScreen(
              idNino: data['idNino'],
              nombreNino: data['nombreNino'],
            );
          },
        ),
        GoRoute(
          path: AppRoutes.alimentacion,
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return AlimentacionScreen(
              idNino: data['idNino'],
              nombreNino: data['nombreNino'],
            );
          },
        ),
        GoRoute(
          path: AppRoutes.salud,
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return SaludScreen(
              idNino: data['idNino'],
              nombreNino: data['nombreNino'],
            );
          },
        ),

        GoRoute(
          path: AppRoutes.asistencia,
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return AsistenciaScreen(
              idNino: data['idNino'],
              nombreNino: data['nombreNino'],
            );
          },
        ),
        GoRoute(
          path: AppRoutes.chatbot,
          builder: (context, state) => const ChatbotScreen(),
        ),
        GoRoute(
          path: AppRoutes.pago,
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return PagoScreen(
              pago: data['pago'],
              nombreNino: data['nombreNino'],
            );
          },
        ),
        GoRoute(
          path: AppRoutes.camara,
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return CamaraScreen(
              idNino: data['idNino'],
              nombreNino: data['nombreNino'],
            );
          },
        ),
        GoRoute(
          path: AppRoutes.chat,
          builder: (context, state) => const ChatScreen(),
        ),
        GoRoute(
          path: AppRoutes.reportes,
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return ReporteScreen(
              idNino: data['idNino'],
              nombreNino: data['nombreNino'],
            );
          },
        ),
        GoRoute(
          path: homeMaestra,
          builder: (context, state) => const HomeMaestraScreen(),
        ),
      ],
    );
  }
}