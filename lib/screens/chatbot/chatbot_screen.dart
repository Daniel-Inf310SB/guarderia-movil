import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/chatbot_service.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final ChatbotService _chatbotService = ChatbotService();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  // Cada mensaje: {'rol': 'user'|'assistant', 'contenido': String}
  List<Map<String, dynamic>> _mensajes = [];
  bool _cargando = true;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _cargarHistorial());
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _cargarHistorial() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    final historial = await _chatbotService.obtenerHistorial(token);
    if (!mounted) return;
    setState(() {
      _mensajes = historial;
      _cargando = false;
    });
    _scrollAlFinal();
  }

  Future<void> _enviarMensaje() async {
    final texto = _controller.text.trim();
    if (texto.isEmpty || _enviando) return;

    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    setState(() {
      _enviando = true;
      _mensajes.add({'rol': 'user', 'contenido': texto});
    });
    _controller.clear();
    _scrollAlFinal();

    final result = await _chatbotService.enviarMensaje(texto, token);

    if (!mounted) return;
    setState(() {
      _enviando = false;
      if (result['ok'] == true) {
        _mensajes.add({'rol': 'assistant', 'contenido': result['respuesta']});
      } else {
        _mensajes.add({
          'rol': 'assistant',
          'contenido': result['error'] ?? 'Ocurrió un error. Intentá de nuevo.',
        });
      }
    });
    _scrollAlFinal();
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
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.smart_toy_outlined, size: 22),
            SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Guardería Bot',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold)),
                Text('Asistente virtual',
                    style:
                    TextStyle(fontSize: 11, color: Colors.white70)),
              ],
            ),
          ],
        ),
      ),
      body: _cargando
          ? const Center(
          child: CircularProgressIndicator(color: Color(0xFF6C63FF)))
          : Column(
        children: [
          Expanded(
            child: _mensajes.isEmpty
                ? _buildVacio()
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _mensajes.length + (_enviando ? 1 : 0),
              itemBuilder: (context, i) {
                if (i == _mensajes.length) {
                  return _burbujaCargando();
                }
                final msg = _mensajes[i];
                final esMio = msg['rol'] == 'user';
                return _burbuja(msg['contenido'] ?? '', esMio);
              },
            ),
          ),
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
          child: const Icon(Icons.smart_toy_outlined,
              color: Color(0xFF6C63FF), size: 36),
        ),
        const SizedBox(height: 16),
        const Text(
          'Preguntame lo que necesites',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2D2D2D)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Sobre tus hijos, horarios,\npagos y más',
          style: TextStyle(fontSize: 13, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );

  Widget _burbuja(String texto, bool esMio) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
        esMio ? MainAxisAlignment.end : MainAxisAlignment.start,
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
              child: const Icon(Icons.smart_toy_outlined,
                  color: Color(0xFF6C63FF), size: 16),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: esMio ? const Color(0xFF6C63FF) : Colors.white,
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
              child: Text(
                texto,
                style: TextStyle(
                  fontSize: 14,
                  color: esMio ? Colors.white : const Color(0xFF2D2D2D),
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _burbujaCargando() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFEEEDFE),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.smart_toy_outlined,
                color: Color(0xFF6C63FF), size: 16),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF6C63FF),
              ),
            ),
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
                hintText: 'Escribí tu pregunta...',
                hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                border: InputBorder.none,
                contentPadding:
                EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
              color: _enviando ? Colors.grey : const Color(0xFF6C63FF),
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