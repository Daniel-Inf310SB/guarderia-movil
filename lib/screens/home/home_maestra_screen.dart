import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/sala_service.dart';
import '../../services/resumen_service.dart';

class HomeMaestraScreen extends StatefulWidget {
  const HomeMaestraScreen({super.key});

  @override
  State<HomeMaestraScreen> createState() => _HomeMaestraScreenState();
}

class _HomeMaestraScreenState extends State<HomeMaestraScreen> {
  final SalaService _salaService = SalaService();
  final ResumenService _resumenService = ResumenService();

  List<Map<String, dynamic>> _salas = [];
  int? _idSalaSeleccionada;
  bool _cargandoSalas = true;

  bool _cerrando = false;
  Map<String, dynamic>? _resultado;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _cargarSalas());
  }

  Future<void> _cargarSalas() async {
    final auth = context.read<AuthProvider>();
    if (auth.token == null) return;

    final salas = await _salaService.getSalas(auth.token!);
    if (!mounted) return;
    setState(() {
      _salas = salas;
      _cargandoSalas = false;
      if (salas.isNotEmpty) {
        _idSalaSeleccionada = salas.first['id_sala'];
      }
    });
  }

  Future<void> _cerrarDia() async {
    final auth = context.read<AuthProvider>();
    if (auth.token == null || _idSalaSeleccionada == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cerrar el día'),
        content: const Text(
          'Se va a generar el resumen del día para todos los niños de la sala. ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() {
      _cerrando = true;
      _error = null;
      _resultado = null;
    });

    final result = await _resumenService.cerrarDiaSala(
        _idSalaSeleccionada!, auth.token!);

    if (!mounted) return;
    setState(() {
      _cerrando = false;
      if (result['ok'] == true) {
        _resultado = result;
      } else {
        _error = result['error'];
      }
    });
  }

  Future<void> _handleLogout() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro que querés cerrar sesión?'),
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
      if (mounted) context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Cierre de día',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('Hola, ${auth.usuario?['nombre'] ?? ''}',
                style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: _cargandoSalas
          ? const Center(
          child: CircularProgressIndicator(color: Color(0xFF6C63FF)))
          : _salas.isEmpty
          ? const Center(child: Text('No hay salas disponibles.'))
          : _buildContenido(),
    );
  }

  Widget _buildContenido() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Seleccioná tu sala',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _idSalaSeleccionada,
                isExpanded: true,
                items: _salas.map((sala) {
                  return DropdownMenuItem<int>(
                    value: sala['id_sala'],
                    child: Text(sala['nombre'] ?? 'Sala'),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _idSalaSeleccionada = value;
                    _resultado = null;
                    _error = null;
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _cerrando ? null : _cerrarDia,
              icon: _cerrando
                  ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.event_available),
              label: Text(_cerrando ? 'Generando...' : 'Cerrar día'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          if (_resultado != null) _buildResultados(),
        ],
      ),
    );
  }

  Widget _buildResultados() {
    final resumenes = List<Map<String, dynamic>>.from(_resultado!['resumenes']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${resumenes.length} niños procesados',
            style: const TextStyle(fontSize: 13, color: Colors.grey)),
        const SizedBox(height: 12),
        ...resumenes.map((r) {
          final asistio = r['asistio'] == true;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  asistio ? Icons.check_circle : Icons.remove_circle_outline,
                  color: asistio ? Colors.green : Colors.orange,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r['nino'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(r['resumen'] ?? '',
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black87)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}