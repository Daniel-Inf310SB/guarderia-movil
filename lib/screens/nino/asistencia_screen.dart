import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../../providers/auth_provider.dart';
import '../../config/api_config.dart';

class AsistenciaScreen extends StatefulWidget {
  final int idNino;
  final String nombreNino;

  const AsistenciaScreen({
    super.key,
    required this.idNino,
    required this.nombreNino,
  });

  @override
  State<AsistenciaScreen> createState() => _AsistenciaScreenState();
}

class _AsistenciaScreenState extends State<AsistenciaScreen> {
  List<dynamic> _registros = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _cargar());
  }

  Future<void> _cargar() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    try {
      final res = await http.get(
        Uri.parse(ApiConfig.asistenciaNino(widget.idNino)),
        headers: ApiConfig.headersAuth(token),
      ).timeout(ApiConfig.timeout);

      print('>>> asistencia status: ${res.statusCode}');
      print('>>> asistencia body: ${res.body}');

      if (mounted) {
        setState(() {
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            _registros = data is List ? data : (data['results'] ?? []);
          }
          _cargando = false;
        });
      }
    } catch (e) {
      print('>>> asistencia error: $e');
      if (mounted) setState(() => _cargando = false);
    }
  }

  int get _totalPresentes =>
      _registros.where((r) => r['estado'] == 'presente').length;
  int get _totalAusentes =>
      _registros.where((r) => r['estado'] == 'ausente').length;
  int get _totalTardanzas =>
      _registros.where((r) => r['estado'] == 'tardanza').length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Asistencia',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(widget.nombreNino,
                style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
      ),
      body: _cargando
          ? const Center(
          child: CircularProgressIndicator(color: Color(0xFF6C63FF)))
          : RefreshIndicator(
        color: const Color(0xFF6C63FF),
        onRefresh: _cargar,
        child: _registros.isEmpty
            ? const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 56, color: Colors.grey),
              SizedBox(height: 12),
              Text('Sin registros de asistencia.',
                  style: TextStyle(color: Colors.grey)),
            ],
          ),
        )
            : ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _statRow(),
            _sectionTitle('Historial'),
            ..._registros.map((r) => _asistenciaCard(r)),
          ],
        ),
      ),
    );
  }

  Widget _statRow() => Row(
    children: [
      _statCard('$_totalPresentes', 'Presentes',
          const Color(0xFF3B6D11), const Color(0xFFEAF3DE)),
      const SizedBox(width: 8),
      _statCard('$_totalAusentes', 'Ausentes',
          const Color(0xFFA32D2D), const Color(0xFFFCEBEB)),
      const SizedBox(width: 8),
      _statCard('$_totalTardanzas', 'Tardanzas',
          const Color(0xFF854F0B), const Color(0xFFEEEDFE)),
    ],
  );

  Widget _statCard(String num, String label, Color color, Color bg) =>
      Expanded(
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(num,
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w500, color: color)),
              Text(label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
      );

  Widget _asistenciaCard(Map r) {
    final estado = r['estado'] ?? '';
    Color badgeColor;
    Color badgeBg;
    IconData icono;

    if (estado == 'presente') {
      badgeColor = const Color(0xFF27500A);
      badgeBg = const Color(0xFFEAF3DE);
      icono = Icons.check_circle_outline;
    } else if (estado == 'ausente') {
      badgeColor = const Color(0xFF791F1F);
      badgeBg = const Color(0xFFFCEBEB);
      icono = Icons.cancel_outlined;
    } else {
      badgeColor = const Color(0xFF633806);
      badgeBg = const Color(0xFFEEEDFE);
      icono = Icons.watch_later_outlined;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icono, color: badgeColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r['fecha'] ?? '',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w500)),
                Row(
                  children: [
                    if (r['hora_ingreso'] != null)
                      Text('Entrada: ${r['hora_ingreso']}',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.grey)),
                    if (r['hora_ingreso'] != null && r['hora_salida'] != null)
                      const Text(' · ',
                          style: TextStyle(fontSize: 11, color: Colors.grey)),
                    if (r['hora_salida'] != null)
                      Text('Salida: ${r['hora_salida']}',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(estado,
                style: TextStyle(
                    fontSize: 11,
                    color: badgeColor,
                    fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 6),
    child: Text(t,
        style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey,
            letterSpacing: 0.6)),
  );
}