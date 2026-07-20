import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../config/api_config.dart';

class CamaraScreen extends StatefulWidget {
  final int idNino;
  final String nombreNino;

  const CamaraScreen({
    super.key,
    required this.idNino,
    required this.nombreNino,
  });

  @override
  State<CamaraScreen> createState() => _CamaraScreenState();
}

class _CamaraScreenState extends State<CamaraScreen> {
  List<dynamic> _camaras = [];
  bool _cargando = true;
  String? _error;
  int? _camaraAbierta;
  final Map<int, WebViewController> _controllers = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _cargar());
  }

  Future<void> _cargar() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    try {
      final res = await http
          .get(
        Uri.parse(ApiConfig.todasCamaras),
        headers: ApiConfig.headersAuth(token),
      )
          .timeout(ApiConfig.timeout);

      if (mounted) {
        setState(() {
          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            _camaras = data is List ? data : (data['results'] ?? []);
          }
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'No se pudo conectar al servidor.';
          _cargando = false;
        });
      }
    }
  }

  WebViewController _getController(String url) {
    final key = url.hashCode;
    if (!_controllers.containsKey(key)) {
      _controllers[key] = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.black)
        ..loadRequest(Uri.parse(url));
    }
    return _controllers[key]!;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Monitoreo en vivo',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: _cargando
          ? const Center(
          child: CircularProgressIndicator(
              color: Color(0xFF6C63FF)))
          : _error != null
          ? _buildError()
          : _camaras.isEmpty
          ? _buildSinCamaras()
          : RefreshIndicator(
        color: const Color(0xFF6C63FF),
        onRefresh: _cargar,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _camaras.length,
          itemBuilder: (context, i) =>
              _camaraCard(_camaras[i], i),
        ),
      ),
    );
  }

  Widget _camaraCard(Map cam, int index) {
    final nombre    = 'Cámara ${(index + 1).toString().padLeft(2, '0')}';
    final sala      = cam['sala_nombre'] ?? 'Sin sala';
    final url       = cam['url_stream'] ?? '';
    final activo    = cam['activo'] == true;
    final abierta   = _camaraAbierta == index;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: abierta
              ? const Color(0xFF6C63FF)
              : Colors.black12,
          width: abierta ? 1.5 : 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Header tarjeta ──────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Ícono cámara
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: activo
                        ? const Color(0xFFEEEDFE)
                        : const Color(0xFFF0F0F0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.videocam_outlined,
                    color: activo
                        ? const Color(0xFF6C63FF)
                        : Colors.grey,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),

                // Nombre y sala
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2D2D2D),
                        ),
                      ),
                      Text(
                        sala,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),

                // Badge estado
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: activo
                        ? const Color(0xFFE8F5E9)
                        : const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: activo
                              ? const Color(0xFF4CAF50)
                              : Colors.redAccent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        activo ? 'En vivo' : 'Sin señal',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: activo
                              ? const Color(0xFF2E7D32)
                              : Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Preview / Player ────────────────────────
          if (activo) ...[
            GestureDetector(
              onTap: () {
                setState(() {
                  _camaraAbierta = abierta ? null : index;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: abierta ? 220 : 160,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    // WebView del stream
                    if (url.isNotEmpty)
                      WebViewWidget(
                        controller: _getController(url),
                      ),

                    // Overlay info inferior
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withOpacity(0.7),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.fiber_manual_record,
                                color: Colors.redAccent, size: 10),
                            const SizedBox(width: 4),
                            Text(
                              'CAM-${(index + 1).toString().padLeft(2, '0')} · $sala',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              abierta
                                  ? Icons.fullscreen_exit
                                  : Icons.fullscreen,
                              color: Colors.white70,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ] else ...[
            // Sin señal
            Container(
              height: 100,
              margin: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.videocam_off,
                        color: Colors.grey, size: 32),
                    SizedBox(height: 6),
                    Text('Sin señal disponible',
                        style: TextStyle(
                            color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }

  Widget _buildError() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.videocam_off, size: 56, color: Colors.grey),
        const SizedBox(height: 16),
        Text(_error!,
            style: const TextStyle(color: Colors.grey),
            textAlign: TextAlign.center),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () {
            setState(() {
              _cargando = true;
              _error = null;
            });
            _cargar();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6C63FF),
            foregroundColor: Colors.white,
          ),
          child: const Text('Reintentar'),
        ),
      ],
    ),
  );

  Widget _buildSinCamaras() => const Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.videocam_off, size: 56, color: Colors.grey),
        SizedBox(height: 16),
        Text(
          'No hay cámaras configuradas\npara esta guardería.',
          style: TextStyle(color: Colors.grey, fontSize: 15),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}