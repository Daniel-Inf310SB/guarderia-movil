import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../../providers/auth_provider.dart';
import '../../config/api_config.dart';

class SaludScreen extends StatefulWidget {
  final int idNino;
  final String nombreNino;

  const SaludScreen({
    super.key,
    required this.idNino,
    required this.nombreNino,
  });

  @override
  State<SaludScreen> createState() => _SaludScreenState();
}

class _SaludScreenState extends State<SaludScreen> {
  List<dynamic> _salud      = [];
  List<dynamic> _medicacion = [];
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
      final resSalud = await http.get(
        Uri.parse(ApiConfig.saludNino(widget.idNino)),
        headers: ApiConfig.headersAuth(token),
      ).timeout(ApiConfig.timeout);

      final resMed = await http.get(
        Uri.parse(ApiConfig.medicacionNino(widget.idNino)),
        headers: ApiConfig.headersAuth(token),
      ).timeout(ApiConfig.timeout);

      if (mounted) {
        setState(() {
          if (resSalud.statusCode == 200) {
            final data = jsonDecode(resSalud.body);
            _salud = data is List ? data : (data['results'] ?? []);
          }
          if (resMed.statusCode == 200) {
            final data = jsonDecode(resMed.body);
            _medicacion = data is List ? data : (data['results'] ?? []);
          }
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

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
            const Text('Estado de salud',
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
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _statRow(),
            _sectionTitle('Síntomas registrados'),
            ..._salud.map((s) => _saludCard(s)),
            if (_salud.isEmpty) _emptyCard('Sin síntomas registrados'),
            _sectionTitle('Medicación'),
            ..._medicacion.map((m) => _medicacionCard(m)),
            if (_medicacion.isEmpty)
              _emptyCard('Sin medicación registrada'),
          ],
        ),
      ),
    );
  }

  Widget _statRow() => Row(
    children: [
      Expanded(
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, right: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F0F0),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _salud.isEmpty ? 'Bien' : 'Alerta',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: _salud.isEmpty
                      ? const Color(0xFF3B6D11)
                      : const Color(0xFFA32D2D),
                ),
              ),
              const Text('Estado hoy',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
      ),
      Expanded(
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, left: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F0F0),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_medicacion.length}',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w500)),
              const Text('Medicamentos',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _saludCard(Map s) => Container(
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
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFFCEBEB),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.monitor_heart_outlined,
              color: Color(0xFFA32D2D), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s['fecha'] ?? '',
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(s['sintomas'] ?? 'Sin síntomas',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500)),
              if (s['observaciones'] != null &&
                  s['observaciones'].toString().isNotEmpty)
                Text(s['observaciones'],
                    style:
                    const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFFCEBEB),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text('Alerta',
              style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFFA32D2D),
                  fontWeight: FontWeight.w500)),
        ),
      ],
    ),
  );

  Widget _medicacionCard(Map m) => Container(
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
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFE6F1FB),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.medication_outlined,
              color: Color(0xFF185FA5), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m['medicamento'] ?? '',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500)),
              Text('${m['dosis']} · ${m['hora']}',
                  style:
                  const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _emptyCard(String msg) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.black12, width: 0.5),
    ),
    child: Text(msg,
        style: const TextStyle(fontSize: 13, color: Colors.grey),
        textAlign: TextAlign.center),
  );

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text(t,
        style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey,
            letterSpacing: 0.6)),
  );
}