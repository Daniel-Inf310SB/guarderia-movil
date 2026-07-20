import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/nino_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/nino_card.dart';
import '../nino/notificaciones_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _cargarDatos());
  }

  Future<void> _cargarDatos() async {
    final auth = context.read<AuthProvider>();
    final ninos = context.read<NinoProvider>();

    if (auth.token == null) return;

    await ninos.cargarNinos(0, auth.token!);
  }

  Future<void> _handleLogout() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Cerrar sesión'),
        content: const Text(
          '¿Estás seguro que querés cerrar sesión?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      await context.read<AuthProvider>().logout();

      if (mounted) {
        context.go(AppRoutes.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ninos = context.watch<NinoProvider>();
    final usuario = auth.usuario;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),

      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,

        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mis hijos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text(
              'Hola, ${usuario?['nombre'] ?? ''}',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white70,
              ),
            ),
          ],
        ),

        actions: [

          // ── NOTIFICACIONES ───────────────────────────
          ValueListenableBuilder<int>(
            valueListenable: context
                .read<AuthProvider>()
                .notificacionService
                .noLeidas,

            builder: (context, noLeidas, _) {
              return Stack(
                children: [

                  IconButton(
                    icon: const Icon(
                      Icons.notifications_outlined,
                    ),

                    tooltip: 'Notificaciones',

                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NotificacionesScreen(
                            token:
                            context.read<AuthProvider>().token ?? '',

                            notificacionService: context
                                .read<AuthProvider>()
                                .notificacionService,
                          ),
                        ),
                      );
                    },
                  ),

                  if (noLeidas > 0)
                    Positioned(
                      right: 8,
                      top: 8,

                      child: Container(
                        width: 16,
                        height: 16,

                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(8),
                        ),

                        child: Center(
                          child: Text(
                            noLeidas > 9 ? '9+' : '$noLeidas',

                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),

          // ── PERFIL ───────────────────────────
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Mi perfil',
            onPressed: () {
              context.push(AppRoutes.perfilTutor);
            },
          ),

          // ── LOGOUT ───────────────────────────
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: _handleLogout,
          ),
        ],
      ),

      body: RefreshIndicator(
        color: const Color(0xFF6C63FF),
        onRefresh: _cargarDatos,
        child: _buildBody(ninos),
      ),
    );
  }

  Widget _buildBody(NinoProvider ninos) {

    // ── CARGANDO ───────────────────────────
    if (ninos.cargando) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF6C63FF),
        ),
      );
    }

    // ── ERROR ───────────────────────────
    if (ninos.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            const Icon(
              Icons.child_care,
              size: 64,
              color: Colors.grey,
            ),

            const SizedBox(height: 16),

            Text(
              ninos.error!,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: _cargarDatos,

              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
              ),

              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    // ── CONTENIDO ───────────────────────────
    return Column(
      children: [

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: ninos.ninos.length,

            itemBuilder: (context, index) {
              final nino = ninos.ninos[index];

              return NinoCard(
                nino: nino,

                onTap: () {
                  context.push(
                    AppRoutes.perfilNino,
                    extra: nino['id_nino'].toString(),
                  );
                },
              );
            },
          ),
        ),

        // ── BANNER CHATBOT ───────────────────────────
        GestureDetector(
          onTap: () {
            context.push(AppRoutes.chatbot);
          },

          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF),
              borderRadius: BorderRadius.circular(16),
            ),

            child: const Row(
              children: [

                Icon(
                  Icons.smart_toy_outlined,
                  color: Colors.white,
                  size: 28,
                ),

                SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [

                      Text(
                        'Asistente de Guardería',

                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      SizedBox(height: 4),

                      Text(
                        'Preguntame sobre horarios, pagos y más',

                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white70,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
        GestureDetector(
          onTap: () => context.push(AppRoutes.chat),
          child: Container(
            margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFF6C63FF), width: 1),
            ),
            child: const Row(
              children: [
                Icon(Icons.chat_outlined,
                    color: Color(0xFF6C63FF), size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chat con la Guardería',
                        style: TextStyle(
                          color: Color(0xFF6C63FF),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Enviá mensajes al personal',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios,
                    color: Colors.grey, size: 16),
              ],
            ),
          ),
        ),

      ],
    );
  }
}