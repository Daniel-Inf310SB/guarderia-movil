import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../../providers/auth_provider.dart';
import '../../config/api_config.dart';

class PagoScreen extends StatefulWidget {
  final Map<String, dynamic> pago;
  final String nombreNino;

  const PagoScreen({
    super.key,
    required this.pago,
    required this.nombreNino,
  });

  @override
  State<PagoScreen> createState() => _PagoScreenState();
}

class _PagoScreenState extends State<PagoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _numeroController    = TextEditingController();
  final _nombreController    = TextEditingController();
  final _fechaController     = TextEditingController();
  final _cvvController       = TextEditingController();
  bool _procesando = false;
  String _tipoTarjeta = '';

  @override
  void dispose() {
    _numeroController.dispose();
    _nombreController.dispose();
    _fechaController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  void _detectarTarjeta(String numero) {
    final n = numero.replaceAll(' ', '');
    if (n.startsWith('4')) {
      setState(() => _tipoTarjeta = 'visa');
    } else if (n.startsWith('5')) {
      setState(() => _tipoTarjeta = 'mastercard');
    } else {
      setState(() => _tipoTarjeta = '');
    }
  }

  String _formatearNumero(String value) {
    final digitos = value.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (int i = 0; i < digitos.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digitos[i]);
    }
    return buffer.toString();
  }

  Future<void> _procesarPago() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _procesando = true);

    // Simulación de procesamiento
    await Future.delayed(const Duration(seconds: 2));

    // ── Llamar al backend para marcar como pagado ──
    try {
      final token = context.read<AuthProvider>().token ?? '';
      final idPago = widget.pago['id_pago'];

      final res = await http.patch(
        Uri.parse('${ApiConfig.baseUrl}/servicios/pagos/$idPago/marcar-pagado/'),
        headers: ApiConfig.headersAuth(token),
      ).timeout(ApiConfig.timeout);

      if (!mounted) return;
      setState(() => _procesando = false);

      if (res.statusCode == 200) {
        _mostrarExito();
      } else {
        _mostrarError();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mostrarError();
    }
  }

  void _mostrarExito() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF3DE),
                borderRadius: BorderRadius.circular(36),
              ),
              child: const Icon(Icons.check_circle_outline,
                  color: Color(0xFF3B6D11), size: 42),
            ),
            const SizedBox(height: 16),
            const Text('¡Pago exitoso!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Se procesó el pago de Bs. ${widget.pago['total']}',
                style: const TextStyle(fontSize: 13, color: Colors.grey),
                textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text('para ${widget.nombreNino}',
                style: const TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 20),
            const Text('Recibirás una confirmación por correo.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Aceptar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarError() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFFCEBEB),
                borderRadius: BorderRadius.circular(36),
              ),
              child: const Icon(Icons.error_outline,
                  color: Color(0xFFA32D2D), size: 42),
            ),
            const SizedBox(height: 16),
            const Text('Error al procesar',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('No se pudo registrar el pago. Intentá de nuevo.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Cerrar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.pago['total'] ?? '0';
    final fecha = widget.pago['fecha'] ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pagar con tarjeta',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            Text('Pago seguro',
                style: TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ── Resumen del pago ──────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF6C63FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total a pagar',
                      style:
                      TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text('Bs. $total',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(widget.nombreNino,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13)),
                  Text('Período: $fecha',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Formulario tarjeta ────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border:
                Border.all(color: Colors.black12, width: 0.5),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tipo tarjeta
                    Row(
                      children: [
                        const Text('Datos de la tarjeta',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500)),
                        const Spacer(),
                        if (_tipoTarjeta == 'visa')
                          const Text('VISA',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A1F71))),
                        if (_tipoTarjeta == 'mastercard')
                          const Text('MASTERCARD',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFEB001B))),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Número tarjeta
                    TextFormField(
                      controller: _numeroController,
                      keyboardType: TextInputType.number,
                      maxLength: 19,
                      decoration: _inputDecoration(
                        label: 'Número de tarjeta',
                        icono: Icons.credit_card_outlined,
                        hint: '1234 5678 9012 3456',
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(16),
                        TextInputFormatter.withFunction((old, newVal) {
                          final text =
                          _formatearNumero(newVal.text);
                          return TextEditingValue(
                            text: text,
                            selection: TextSelection.collapsed(
                                offset: text.length),
                          );
                        }),
                      ],
                      onChanged: _detectarTarjeta,
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'Ingresá el número de tarjeta';
                        }
                        if (v.replaceAll(' ', '').length < 16) {
                          return 'Número de tarjeta incompleto';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Nombre titular
                    TextFormField(
                      controller: _nombreController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: _inputDecoration(
                        label: 'Nombre del titular',
                        icono: Icons.person_outline,
                        hint: 'JUAN PÉREZ',
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'Ingresá el nombre del titular';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Fecha y CVV
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _fechaController,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration(
                              label: 'Vencimiento',
                              icono: Icons.calendar_today_outlined,
                              hint: 'MM/AA',
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                              TextInputFormatter.withFunction(
                                      (old, newVal) {
                                    var text = newVal.text;
                                    if (text.length >= 2) {
                                      text =
                                      '${text.substring(0, 2)}/${text.substring(2)}';
                                    }
                                    return TextEditingValue(
                                      text: text,
                                      selection: TextSelection.collapsed(
                                          offset: text.length),
                                    );
                                  }),
                            ],
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Requerido';
                              }
                              if (v.length < 5) {
                                return 'Fecha inválida';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _cvvController,
                            keyboardType: TextInputType.number,
                            obscureText: true,
                            maxLength: 3,
                            decoration: _inputDecoration(
                              label: 'CVV',
                              icono: Icons.lock_outline,
                              hint: '123',
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Requerido';
                              }
                              if (v.length < 3) {
                                return 'CVV inválido';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Botón pagar
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed:
                        _procesando ? null : _procesarPago,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6C63FF),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _procesando
                            ? const Row(
                          mainAxisAlignment:
                          MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text('Procesando...',
                                style: TextStyle(fontSize: 16)),
                          ],
                        )
                            : const Text(
                          'Pagar ahora',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Seguridad ─────────────────────────────
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 14, color: Colors.grey),
                SizedBox(width: 4),
                Text('Pago seguro con encriptación SSL',
                    style:
                    TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icono,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icono, color: const Color(0xFF6C63FF), size: 20),
      filled: true,
      fillColor: const Color(0xFFF5F5F5),
      counterText: '',
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
        const BorderSide(color: Color(0xFFE0E0E0), width: 0.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
        const BorderSide(color: Color(0xFF6C63FF), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
        const BorderSide(color: Colors.redAccent, width: 0.5),
      ),
    );
  }
}