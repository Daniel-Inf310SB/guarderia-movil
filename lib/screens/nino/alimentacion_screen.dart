import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../../providers/auth_provider.dart';
import '../../config/api_config.dart';

class AlimentacionScreen extends StatefulWidget {
  final int idNino;
  final String nombreNino;

  const AlimentacionScreen({
    super.key,
    required this.idNino,
    required this.nombreNino,
  });

  @override
  State<AlimentacionScreen> createState() => _AlimentacionScreenState();
}

class _AlimentacionScreenState extends State<AlimentacionScreen> {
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
        Uri.parse(ApiConfig.alimentacionNino(widget.idNino)),
        headers: ApiConfig.headersAuth(token),
      ).timeout(ApiConfig.timeout);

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
      if (mounted) setState(() => _cargando = false);
    }
  }

  IconData _iconoPorHora(String horario) {
    final hora = int.tryParse(horario.split(':')[0]) ?? 12;
    if (hora < 10) return Icons.wb_sunny_outlined;
    if (hora < 14) return Icons.wb_cloudy_outlined;
    return Icons.nightlight_outlined;
  }

  Color _colorPorHora(String horario) {
    final hora = int.tryParse(horario.split(':')[0]) ?? 12;
    if (hora < 10) return const Color(0xFF3B6D11);
    if (hora < 14) return const Color(0xFF0F6E56);
    return const Color(0xFF854F0B);
  }

  Color _bgPorHora(String horario) {
    final hora = int.tryParse(horario.split(':')[0]) ?? 12;
    if (hora < 10) return const Color(0xFFEAF3DE);
    if (hora < 14) return const Color(0xFFE1F5EE);
    return const Color(0xFFEEEDFE);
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
            const Text('Alimentación',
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
            child: Text('Sin registros de alimentación.',
                style: TextStyle(color: Colors.grey)))
            : ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _statRow(),
            _sectionTitle('Registro del día'),
            _registrosCard(),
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
              Text('${_registros.length}',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w500)),
              const Text('Comidas hoy',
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
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Normal',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w500)),
              Text('Tipo de dieta',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _registrosCard() => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.black12, width: 0.5),
    ),
    child: Column(
      children: _registros.asMap().entries.map((entry) {
        final i = entry.key;
        final r = entry.value;
        final horario = r['horario'] ?? '00:00';
        return Column(
          children: [
            if (i > 0)
              const Divider(height: 1, color: Color(0xFFEEEEEE)),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: _bgPorHora(horario),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(_iconoPorHora(horario),
                        color: _colorPorHora(horario), size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${r['tipo_comida']} · $horario',
                            style: const TextStyle(
                                fontSize: 11, color: Colors.grey)),
                        Text(r['tipo_comida'] ?? '',
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w500)),
                        if (r['observaciones'] != null &&
                            r['observaciones'].toString().isNotEmpty)
                          Text(r['observaciones'],
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }).toList(),
    ),
  );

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