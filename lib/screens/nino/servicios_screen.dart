import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../../providers/auth_provider.dart';
import '../../config/api_config.dart';
import 'package:go_router/go_router.dart';
import '../../routes/app_routes.dart';

class ServiciosScreen extends StatefulWidget {
  final int idNino;
  final String nombreNino;

  const ServiciosScreen({
    super.key,
    required this.idNino,
    required this.nombreNino,
  });

  @override
  State<ServiciosScreen> createState() => _ServiciosScreenState();
}

class _ServiciosScreenState extends State<ServiciosScreen> {
  List<dynamic> _servicios = [];
  List<dynamic> _pagos     = [];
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
      final resServ = await http.get(
        Uri.parse(ApiConfig.serviciosNino(widget.idNino)),
        headers: ApiConfig.headersAuth(token),
      ).timeout(ApiConfig.timeout);

      final resPagos = await http.get(
        Uri.parse(ApiConfig.pagosNino(widget.idNino)),
        headers: ApiConfig.headersAuth(token),
      ).timeout(ApiConfig.timeout);

      if (mounted) {
        setState(() {
          if (resServ.statusCode == 200) {
            final data = jsonDecode(resServ.body);
            _servicios = data is List ? data : (data['results'] ?? []);
          }
          if (resPagos.statusCode == 200) {
            final data = jsonDecode(resPagos.body);
            _pagos = data is List ? data : (data['results'] ?? []);
          }
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  double get _totalMensual {
    double total = 0;
    for (final s in _servicios) {
      if (s['tipo'] == 'mensual') {
        total += double.tryParse(s['precio'].toString()) ?? 0;
      }
    }
    return total;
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
            const Text('Servicios',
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
            _sectionTitle('Servicios contratados'),
            ..._servicios.map((s) => _servicioCard(s)),
            if (_servicios.isEmpty)
              _emptyCard('Sin servicios registrados'),
            _sectionTitle('Total mensual'),
            _totalCard(),
            _sectionTitle('Historial de pagos'),
            ..._pagos.map((p) => _pagoCard(p)),
            if (_pagos.isEmpty)
              _emptyCard('Sin pagos registrados'),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text(t,
        style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey,
            letterSpacing: 0.6,
            textBaseline: TextBaseline.alphabetic)),
  );

  Widget _servicioCard(Map s) {
    final tipo = s['tipo'] ?? '';
    final icono = tipo == 'alimentacion'
        ? Icons.restaurant_outlined
        : tipo == 'transporte'
        ? Icons.directions_bus_outlined
        : Icons.business_outlined;
    final color = tipo == 'alimentacion'
        ? const Color(0xFF0F6E56)
        : tipo == 'transporte'
        ? const Color(0xFF185FA5)
        : const Color(0xFF534AB7);
    final bg = tipo == 'alimentacion'
        ? const Color(0xFFE1F5EE)
        : tipo == 'transporte'
        ? const Color(0xFFE6F1FB)
        : const Color(0xFFEEEDFE);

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
            width: 36, height: 36,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
            child: Icon(icono, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s['nombre'] ?? '',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                Text('${s['tipo']} · Bs. ${s['precio']}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF3DE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('Activo',
                style: TextStyle(fontSize: 11, color: Color(0xFF3B6D11), fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _totalCard() => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.black12, width: 0.5),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Servicios mensuales',
            style: TextStyle(fontSize: 13, color: Colors.grey)),
        Text('Bs. ${_totalMensual.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      ],
    ),
  );

  Widget _pagoCard(Map p) {
    final estado = p['estado'] ?? '';
    Color badgeColor;
    Color badgeBg;
    if (estado == 'pagado') {
      badgeColor = const Color(0xFF27500A);
      badgeBg = const Color(0xFFEAF3DE);
    } else if (estado == 'pendiente') {
      badgeColor = const Color(0xFF854F0B);
      badgeBg = const Color(0xFFEEEDFE);
    } else {
      badgeColor = const Color(0xFF791F1F);
      badgeBg = const Color(0xFFFCEBEB);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p['fecha'] ?? '',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w500)),
                    Text(
                        'Bs. ${p['total']} · ${p['cantidad_items'] ?? 0} servicios',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey)),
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
          if (estado == 'pendiente') ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.push(
                  AppRoutes.pago,
                  extra: {
                    'pago': Map<String, dynamic>.from(p),
                    'nombreNino': widget.nombreNino,
                  },
                ),
                icon: const Icon(Icons.credit_card_outlined, size: 18),
                label: const Text('Pagar con tarjeta'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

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
}