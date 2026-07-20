import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/auth_provider.dart';
import '../../providers/nino_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/resumen_service.dart';

class PerfilNinoScreen extends StatefulWidget {
  final int idNino;

  const PerfilNinoScreen({super.key, required this.idNino});

  @override
  State<PerfilNinoScreen> createState() => _PerfilNinoScreenState();
}

class _PerfilNinoScreenState extends State<PerfilNinoScreen> {
  final ResumenService _resumenService = ResumenService();
  bool _cargandoResumen = false;
  String? _resumenTexto;
  String? _resumenError;
  bool? _asistio;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _cargarNino());
  }

  Future<void> _cargarNino() async {
    final auth = context.read<AuthProvider>();
    if (auth.token == null) return;
    await context.read<NinoProvider>().cargarNinoPorId(widget.idNino, auth.token!);
  }

  Future<void> _generarResumen({bool forzar = false}) async {
    final auth = context.read<AuthProvider>();
    if (auth.token == null) return;

    setState(() {
      _cargandoResumen = true;
      _resumenError = null;
    });

    final result = await _resumenService.getResumenDiario(
        widget.idNino, auth.token!, forzar: forzar);

    if (!mounted) return;
    setState(() {
      _cargandoResumen = false;
      if (result['ok'] == true) {
        _resumenTexto = (result['resumen'] as String).isNotEmpty
            ? result['resumen']
            : 'Aún no hay actividad suficiente para generar el resumen de hoy.';
        _asistio = result['asistio'];
      } else {
        _resumenError = result['error'];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ninos = context.watch<NinoProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        title: const Text('Perfil del niño'),
        elevation: 0,
      ),
      body: ninos.cargando
          ? const Center(
          child: CircularProgressIndicator(color: Color(0xFF6C63FF)))
          : ninos.ninoSeleccionado == null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline,
                size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              ninos.error ?? 'No se encontró información.',
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _cargarNino,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
              ),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      )
          : _buildContenido(ninos.ninoSeleccionado!),
    );
  }

  Widget _buildContenido(Map<String, dynamic> nino) {
    final nombre = nino['nombre'] ?? '';
    final edad = nino['edad'] ?? 0;
    final foto = nino['foto'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: foto != null && foto.toString().isNotEmpty
                  ? CachedNetworkImage(
                imageUrl: foto,
                width: 120,
                height: 120,
                fit: BoxFit.cover,
                errorWidget: (c, u, e) => _avatarDefault(),
              )
                  : _avatarDefault(),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            nombre,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$edad ${edad == 1 ? 'año' : 'años'}',
            style: const TextStyle(fontSize: 15, color: Colors.grey),
          ),
          const SizedBox(height: 28),
          _infoCard(
            icono: Icons.cake_outlined,
            titulo: 'Fecha de nacimiento',
            valor: nino['fecha_nacimiento'] ?? 'No registrada',
          ),
          const SizedBox(height: 12),
          _infoCard(
            icono: Icons.meeting_room_outlined,
            titulo: 'Sala asignada',
            valor: nino['sala'] ?? 'No asignada',
          ),
          const SizedBox(height: 28),
          _resumenCard(),
          const SizedBox(height: 28),
          _botonNavegar(
            context,
            icono: Icons.calendar_today_outlined,
            titulo: 'Asistencia',
            ruta: AppRoutes.asistencia,
            nino: nino,
          ),
          _botonNavegar(
            context,
            icono: Icons.videocam_outlined,
            titulo: 'Ver cámaras en vivo',
            ruta: AppRoutes.camara,
            nino: nino,
          ),
          const SizedBox(height: 10),
          _botonNavegar(
            context,
            icono: Icons.restaurant_outlined,
            titulo: 'Alimentación',
            ruta: AppRoutes.alimentacion,
            nino: nino,
          ),
          const SizedBox(height: 10),
          _botonNavegar(
            context,
            icono: Icons.monitor_heart_outlined,
            titulo: 'Estado de salud',
            ruta: AppRoutes.salud,
            nino: nino,
          ),
          const SizedBox(height: 10),
          _botonNavegar(
            context,
            icono: Icons.payment_outlined,
            titulo: 'Servicios y pagos',
            ruta: AppRoutes.servicios,
            nino: nino,
          ),
          const SizedBox(height: 28),
          _botonNavegar(
            context,
            icono: Icons.analytics_outlined,
            titulo: 'Reportes',
            ruta: AppRoutes.reportes,
            nino: nino,
          ),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () =>
                  context.push(AppRoutes.infoMedica, extra: nino),
              icon: const Icon(Icons.medical_information_outlined),
              label: const Text(
                'Ver información médica',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resumenCard() {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEEDFE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.auto_awesome,
                    color: Color(0xFF6C63FF), size: 22),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'Resumen del día (IA)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_cargandoResumen)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF6C63FF)),
              ),
            )
          else if (_resumenError != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_resumenError!,
                    style: const TextStyle(color: Colors.red, fontSize: 13)),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => _generarResumen(),
                  child: const Text('Reintentar'),
                ),
              ],
            )
          else if (_resumenTexto != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_asistio == false)
                        const Padding(
                          padding: EdgeInsets.only(right: 8, top: 2),
                          child: Icon(Icons.remove_circle_outline,
                              color: Colors.orange, size: 18),
                        ),
                      Expanded(
                        child: Text(
                          _resumenTexto!,
                          style: const TextStyle(
                              fontSize: 14, color: Color(0xFF444444), height: 1.4),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _generarResumen(forzar: true),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Regenerar', style: TextStyle(fontSize: 13)),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF6C63FF),
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _generarResumen(),
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('Generar resumen del día'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF6C63FF),
                    side: const BorderSide(color: Color(0xFF6C63FF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _infoCard({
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo,
                  style:
                  const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 2),
              Text(valor,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF2D2D2D))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _botonNavegar(
      BuildContext context, {
        required IconData icono,
        required String titulo,
        required String ruta,
        required Map<String, dynamic> nino,
      }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: () => context.push(
          ruta,
          extra: {
            'idNino': nino['id_nino'],
            'nombreNino': nino['nombre'],
          },
        ),
        icon: Icon(icono, size: 20),
        label: Text(
          titulo,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF6C63FF),
          side: const BorderSide(color: Color(0xFF6C63FF)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _avatarDefault() {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: const Color(0xFFEEEDFE),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Icon(
        Icons.child_care,
        size: 56,
        color: Color(0xFF6C63FF),
      ),
    );
  }
}