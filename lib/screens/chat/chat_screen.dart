import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../../providers/auth_provider.dart';
import '../../config/api_config.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller     = TextEditingController();
  final _scrollController = ScrollController();
  List<dynamic> _mensajes = [];
  bool _cargando       = true;
  bool _enviando       = false;
  Timer? _timer;

  // ID del admin/personal al que se envían los mensajes
  // Se obtiene automáticamente del primer mensaje o se usa el admin
  int? _receptorId;
  String _receptorNombre = 'Guardería';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _iniciar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _iniciar() async {
    await _buscarAdmin();
    await _cargarMensajes();
    // Polling cada 10 segundos para nuevos mensajes
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      _cargarMensajes(silencioso: true);
    });
  }

  Future<void> _buscarAdmin() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    try {
      // Buscar usuarios con rol Administrador
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/usuarios/?rol=Administrador'),
        headers: ApiConfig.headersAuth(token),
      ).timeout(ApiConfig.timeout);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final lista = data is List ? data : (data['results'] ?? []);
        if (lista.isNotEmpty) {
          setState(() {
            _receptorId     = lista[0]['id_usuario'];
            _receptorNombre = lista[0]['nombre'] ?? 'Guardería';
          });
        }
      }
    } catch (e) {
      // silencioso
    }
  }

  Future<void> _cargarMensajes({bool silencioso = false}) async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;
    if (_receptorId == null) return;

    try {
      final res = await http.get(
        Uri.parse(ApiConfig.conversacion(_receptorId!)),
        headers: ApiConfig.headersAuth(token),
      ).timeout(ApiConfig.timeout);

      if (res.statusCode == 200 && mounted) {
        final data    = jsonDecode(res.body);
        final lista   = data is List ? data : (data['results'] ?? []);
        final hadMsgs = _mensajes.length;

        setState(() {
          _mensajes = lista;
          _cargando = false;
        });

        // Scroll al final si hay mensajes nuevos
        if (lista.length != hadMsgs) {
          _scrollAlFinal();
        }
      } else if (!silencioso && mounted) {
        setState(() => _cargando = false);
      }
    } catch (e) {
      if (!silencioso && mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  Future<void> _enviarMensaje() async {
    final texto = _controller.text.trim();
    if (texto.isEmpty || _receptorId == null) return;

    final token   = context.read<AuthProvider>().token;
    final usuario = context.read<AuthProvider>().usuario;
    if (token == null) return;

    setState(() => _enviando = true);
    _controller.clear();

    try {
      final res = await http.post(
        Uri.parse(ApiConfig.mensajes),
        headers: ApiConfig.headersAuth(token),
        body: jsonEncode({
          'id_receptor': _receptorId,
          'mensaje':     texto,
        }),
      ).timeout(ApiConfig.timeout);

      if (res.statusCode == 201 && mounted) {
        await _cargarMensajes(silencioso: true);
        _scrollAlFinal();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo enviar el mensaje.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        _controller.text = texto;
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _scrollAlFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<AuthProvider>().usuario;
    final miId    = usuario?['id_usuario'];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.support_agent,
                  color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Chat con la Guardería',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold)),
                Text(_receptorNombre,
                    style: const TextStyle(
                        fontSize: 11, color: Colors.white70)),
              ],
            ),
          ],
        ),
      ),
      body: _cargando
          ? const Center(
          child: CircularProgressIndicator(
              color: Color(0xFF6C63FF)))
          : Column(
        children: [
          // ── Mensajes ─────────────────────────
          Expanded(
            child: _mensajes.isEmpty
                ? _buildVacio()
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _mensajes.length,
              itemBuilder: (context, i) {
                final msg   = _mensajes[i];
                final esMio = msg['id_emisor'] == miId;
                return _burbuja(msg, esMio);
              },
            ),
          ),

          // ── Input ─────────────────────────────
          _buildInput(),
        ],
      ),
    );
  }

  Widget _buildVacio() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: const Color(0xFFEEEDFE),
            borderRadius: BorderRadius.circular(36),
          ),
          child: const Icon(Icons.chat_bubble_outline,
              color: Color(0xFF6C63FF), size: 36),
        ),
        const SizedBox(height: 16),
        const Text(
          'Iniciá una conversación',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2D2D2D)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Enviá un mensaje al personal\nde la guardería',
          style: TextStyle(fontSize: 13, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );

  Widget _burbuja(Map msg, bool esMio) {
    final texto  = msg['mensaje'] ?? '';
    final fecha  = msg['fecha']   ?? '';
    final nombre = esMio
        ? 'Vos'
        : (msg['emisor_nombre'] ?? _receptorNombre);

    // Formatear fecha
    String horaFormateada = '';
    try {
      final dt = DateTime.parse(fecha).toLocal();
      horaFormateada =
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      horaFormateada = fecha;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment:
        esMio ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Nombre
          Padding(
            padding: const EdgeInsets.only(bottom: 4, left: 4, right: 4),
            child: Text(
              nombre,
              style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500),
            ),
          ),

          // Burbuja
          Row(
            mainAxisAlignment: esMio
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!esMio) ...[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEEDFE),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.support_agent,
                      color: Color(0xFF6C63FF), size: 16),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: esMio
                        ? const Color(0xFF6C63FF)
                        : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(esMio ? 16 : 4),
                      bottomRight: Radius.circular(esMio ? 4 : 16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        texto,
                        style: TextStyle(
                          fontSize: 14,
                          color:
                          esMio ? Colors.white : const Color(0xFF2D2D2D),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        horaFormateada,
                        style: TextStyle(
                          fontSize: 10,
                          color: esMio
                              ? Colors.white60
                              : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (esMio) ...[
                const SizedBox(width: 6),
                const Icon(Icons.check_circle_outline,
                    color: Colors.grey, size: 14),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInput() => Container(
    padding: EdgeInsets.only(
      left: 16,
      right: 16,
      top: 10,
      bottom: MediaQuery.of(context).padding.bottom + 10,
    ),
    decoration: BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.06),
          blurRadius: 10,
          offset: const Offset(0, -2),
        ),
      ],
    ),
    child: Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                  color: const Color(0xFFE0E0E0), width: 0.5),
            ),
            child: TextField(
              controller: _controller,
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _enviarMensaje(),
              decoration: const InputDecoration(
                hintText: 'Escribí un mensaje...',
                hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: _enviando ? null : _enviarMensaje,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _enviando
                  ? Colors.grey
                  : const Color(0xFF6C63FF),
              borderRadius: BorderRadius.circular(22),
            ),
            child: _enviando
                ? const Padding(
              padding: EdgeInsets.all(10),
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : const Icon(Icons.send_rounded,
                color: Colors.white, size: 20),
          ),
        ),
      ],
    ),
  );
}