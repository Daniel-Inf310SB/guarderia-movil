import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/usuario_service.dart';

class PerfilTutorScreen extends StatefulWidget {
  const PerfilTutorScreen({super.key});

  @override
  State<PerfilTutorScreen> createState() => _PerfilTutorScreenState();
}

class _PerfilTutorScreenState extends State<PerfilTutorScreen> {
  final UsuarioService _usuarioService = UsuarioService();
  Map<String, dynamic>? _tutor;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _cargarPerfil());
  }

  Future<void> _cargarPerfil() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    print('>>> Cargando perfil tutor...');
    final tutor = await _usuarioService.getMiPerfilTutor(token);
    print('>>> Tutor data: $tutor');

    if (mounted) {
      setState(() {
        _tutor = tutor;
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<AuthProvider>().usuario;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        title: const Text('Mi perfil'),
        elevation: 0,
      ),
      body: _cargando
          ? const Center(
        child: CircularProgressIndicator(color: Color(0xFF6C63FF)),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // ── Avatar ─────────────────────────────
            Center(
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.person,
                  size: 48,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _tutor?['nombre'] ?? usuario?['nombre'] ?? '',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D2D2D),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEEEDFE),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Tutor',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6C63FF),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 28),

            // ── Datos del tutor ────────────────────
            _infoTile(
              icono: Icons.email_outlined,
              titulo: 'Correo electrónico',
              valor: usuario?['email'] ?? 'No registrado',
            ),
            const SizedBox(height: 12),
            _infoTile(
              icono: Icons.badge_outlined,
              titulo: 'Carnet de identidad',
              valor: _tutor?['ci'] ?? 'No registrado',
            ),
            const SizedBox(height: 12),
            _infoTile(
              icono: Icons.phone_outlined,
              titulo: 'Teléfono',
              valor: _tutor?['telefono'] ?? 'No registrado',
            ),
            const SizedBox(height: 12),
            _infoTile(
              icono: Icons.home_outlined,
              titulo: 'Dirección',
              valor: _tutor?['direccion'] ?? 'No registrada',
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTile({
    required IconData icono,
    required String titulo,
    required String valor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEEEDFE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, color: const Color(0xFF6C63FF), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 2),
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}