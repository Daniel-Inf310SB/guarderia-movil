import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart' as ex;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/auth_provider.dart';
import '../../config/api_config.dart';

class ReporteScreen extends StatefulWidget {
  final int idNino;
  final String nombreNino;

  const ReporteScreen({
    super.key,
    required this.idNino,
    required this.nombreNino,
  });

  @override
  State<ReporteScreen> createState() => _ReporteScreenState();
}

class _ReporteScreenState extends State<ReporteScreen> {
  String _tipoReporte  = 'pagos';
  String _periodo      = 'mes';
  bool   _cargando     = false;
  bool   _generado     = false;
  bool   _procesandoIA = false;
  Map<String, dynamic> _datos = {};

  final _iaController = TextEditingController();

  @override
  void dispose() {
    _iaController.dispose();
    super.dispose();
  }

  // ── Procesar comando con Claude ────────────────────────
  Future<void> _procesarComandoIA(String texto) async {
    if (texto.trim().isEmpty) return;
    setState(() => _procesandoIA = true);

    try {
      final response = await http.post(
        Uri.parse('https://api.anthropic.com/v1/messages'),
        headers: {
          'Content-Type': 'application/json',
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': 'claude-sonnet-4-20250514',
          'max_tokens': 100,
          'messages': [
            {
              'role': 'user',
              'content':
              'Eres un asistente de guardería. El usuario dice: "$texto". '
                  'Respondé SOLO con un JSON sin explicación ni backticks: '
                  '{"tipo": "pagos|alimentacion|salud", "periodo": "hoy|semana|mes"}. '
                  'Detectá el tipo de reporte y período que quiere ver.',
            }
          ],
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data     = jsonDecode(response.body);
        final respText = data['content'][0]['text'] as String;
        final clean    = respText
            .replaceAll('```json', '')
            .replaceAll('```', '')
            .trim();
        final parsed   = jsonDecode(clean);

        setState(() {
          _tipoReporte = parsed['tipo']    ?? _tipoReporte;
          _periodo     = parsed['periodo'] ?? _periodo;
          _iaController.clear();
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'IA detectó: ${_tituloReporte()} · $_periodo'),
              backgroundColor: const Color(0xFF6C63FF),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        await _generarReporte();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo procesar el comando.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesandoIA = false);
    }
  }

  // ── Cargar datos del backend ───────────────────────────
  Future<void> _generarReporte() async {
    setState(() {
      _cargando = true;
      _generado = false;
    });
    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    try {
      Map<String, dynamic> resultado = {};

      switch (_tipoReporte) {
        case 'pagos':
          final r = await http.get(
            Uri.parse(ApiConfig.reportePagos(widget.idNino)),
            headers: ApiConfig.headersAuth(token),
          ).timeout(ApiConfig.timeout);
          if (r.statusCode == 200) {
            final data = jsonDecode(r.body);
            resultado['items'] =
            data is List ? data : (data['results'] ?? []);
          }
          break;

        case 'alimentacion':
          final r = await http.get(
            Uri.parse(ApiConfig.reporteAlimentacion(widget.idNino)),
            headers: ApiConfig.headersAuth(token),
          ).timeout(ApiConfig.timeout);
          if (r.statusCode == 200) {
            final data = jsonDecode(r.body);
            resultado['items'] =
            data is List ? data : (data['results'] ?? []);
          }
          break;

        case 'salud':
          final rSalud = await http.get(
            Uri.parse(ApiConfig.reporteSalud(widget.idNino)),
            headers: ApiConfig.headersAuth(token),
          ).timeout(ApiConfig.timeout);
          final rMed = await http.get(
            Uri.parse(ApiConfig.reporteMedicacion(widget.idNino)),
            headers: ApiConfig.headersAuth(token),
          ).timeout(ApiConfig.timeout);
          if (rSalud.statusCode == 200) {
            final data = jsonDecode(rSalud.body);
            resultado['salud'] =
            data is List ? data : (data['results'] ?? []);
          }
          if (rMed.statusCode == 200) {
            final data = jsonDecode(rMed.body);
            resultado['medicacion'] =
            data is List ? data : (data['results'] ?? []);
          }
          break;
      }

      setState(() {
        _datos    = resultado;
        _cargando = false;
        _generado = true;
      });
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  // ── Exportar PDF ───────────────────────────────────────
  Future<void> _exportarPDF() async {
    final pdf   = pw.Document();
    final fecha = DateTime.now();

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (context) => [
        pw.Header(
          level: 0,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Sistema de Guardería',
                  style: pw.TextStyle(
                      fontSize: 10, color: PdfColors.grey600)),
              pw.SizedBox(height: 4),
              pw.Text(_tituloReporte(),
                  style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 4),
              pw.Text(
                'Niño: ${widget.nombreNino}  |  Período: $_periodo  |  '
                    'Fecha: ${fecha.day}/${fecha.month}/${fecha.year}',
                style: pw.TextStyle(
                    fontSize: 10, color: PdfColors.grey700),
              ),
              pw.Divider(),
            ],
          ),
        ),
        ..._buildPDFContent(),
      ],
    ));

    final bytes = await pdf.save();
    final dir   = await getTemporaryDirectory();
    final file  = File(
        '${dir.path}/reporte_${_tipoReporte}_${widget.idNino}.pdf');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Reporte ${_tituloReporte()} — ${widget.nombreNino}',
    );
  }

  List<pw.Widget> _buildPDFContent() {
    final items = _datos['items'] as List? ?? [];

    switch (_tipoReporte) {
      case 'pagos':
        if (items.isEmpty) return [pw.Text('Sin pagos registrados.')];
        return [
          pw.TableHelper.fromTextArray(
            headers: ['Fecha', 'Total (Bs.)', 'Estado', 'Servicios'],
            data: items.map((p) => [
              p['fecha']?.toString() ?? '',
              p['total']?.toString() ?? '0',
              p['estado']?.toString() ?? '',
              (p['cantidad_items'] ?? 0).toString(),
            ]).toList(),
            headerStyle:
            pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration:
            const pw.BoxDecoration(color: PdfColors.indigo100),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Total: ${items.length}  |  '
                'Pagados: ${items.where((p) => p['estado'] == 'pagado').length}  |  '
                'Pendientes: ${items.where((p) => p['estado'] == 'pendiente').length}',
            style: pw.TextStyle(
                fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
        ];

      case 'alimentacion':
        if (items.isEmpty) {
          return [pw.Text('Sin registros de alimentación.')];
        }
        return [
          pw.TableHelper.fromTextArray(
            headers: ['Tipo de Comida', 'Horario', 'Observaciones'],
            data: items.map((a) => [
              a['tipo_comida']?.toString() ?? '',
              a['horario']?.toString() ?? '',
              a['observaciones']?.toString() ?? 'Sin observaciones',
            ]).toList(),
            headerStyle:
            pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration:
            const pw.BoxDecoration(color: PdfColors.green100),
          ),
          pw.SizedBox(height: 16),
          pw.Text('Total registros: ${items.length}',
              style: pw.TextStyle(
                  fontSize: 11, fontWeight: pw.FontWeight.bold)),
        ];

      case 'salud':
        final salud   = _datos['salud']      as List? ?? [];
        final medic   = _datos['medicacion'] as List? ?? [];
        final widgets = <pw.Widget>[];
        widgets.add(pw.Text('Registros de salud',
            style: pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold)));
        widgets.add(pw.SizedBox(height: 8));
        if (salud.isEmpty) {
          widgets.add(pw.Text('Sin registros de salud.'));
        } else {
          widgets.add(pw.TableHelper.fromTextArray(
            headers: ['Fecha', 'Síntomas', 'Observaciones'],
            data: salud.map((s) => [
              s['fecha']?.toString() ?? '',
              s['sintomas']?.toString() ?? 'Sin síntomas',
              s['observaciones']?.toString() ?? '',
            ]).toList(),
            headerStyle:
            pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration:
            const pw.BoxDecoration(color: PdfColors.red100),
          ));
        }
        widgets.add(pw.SizedBox(height: 16));
        widgets.add(pw.Text('Medicación',
            style: pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold)));
        widgets.add(pw.SizedBox(height: 8));
        if (medic.isEmpty) {
          widgets.add(pw.Text('Sin medicación registrada.'));
        } else {
          widgets.add(pw.TableHelper.fromTextArray(
            headers: ['Medicamento', 'Dosis', 'Hora'],
            data: medic.map((m) => [
              m['medicamento']?.toString() ?? '',
              m['dosis']?.toString() ?? '',
              m['hora']?.toString() ?? '',
            ]).toList(),
            headerStyle:
            pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(
                color: PdfColors.orange100),
          ));
        }
        return widgets;

      default:
        return [pw.Text('Sin datos.')];
    }
  }

  // ── Exportar Excel ─────────────────────────────────────
  Future<void> _exportarExcel() async {
    final excel = ex.Excel.createExcel();
    final items = _datos['items'] as List? ?? [];

    switch (_tipoReporte) {
      case 'pagos':
        final sheet = excel[_tituloReporte()];
        sheet.appendRow([
          ex.TextCellValue('Fecha'),
          ex.TextCellValue('Total (Bs.)'),
          ex.TextCellValue('Estado'),
          ex.TextCellValue('Cantidad Servicios'),
        ]);
        for (final p in items) {
          sheet.appendRow([
            ex.TextCellValue(p['fecha']?.toString() ?? ''),
            ex.TextCellValue(p['total']?.toString() ?? '0'),
            ex.TextCellValue(p['estado']?.toString() ?? ''),
            ex.TextCellValue(
                (p['cantidad_items'] ?? 0).toString()),
          ]);
        }
        break;

      case 'alimentacion':
        final sheet = excel[_tituloReporte()];
        sheet.appendRow([
          ex.TextCellValue('Tipo de Comida'),
          ex.TextCellValue('Horario'),
          ex.TextCellValue('Observaciones'),
        ]);
        for (final a in items) {
          sheet.appendRow([
            ex.TextCellValue(a['tipo_comida']?.toString() ?? ''),
            ex.TextCellValue(a['horario']?.toString() ?? ''),
            ex.TextCellValue(
                a['observaciones']?.toString() ?? ''),
          ]);
        }
        break;

      case 'salud':
        final salud = _datos['salud']      as List? ?? [];
        final medic = _datos['medicacion'] as List? ?? [];
        final sheetSalud = excel['Salud'];
        sheetSalud.appendRow([
          ex.TextCellValue('Fecha'),
          ex.TextCellValue('Síntomas'),
          ex.TextCellValue('Observaciones'),
        ]);
        for (final s in salud) {
          sheetSalud.appendRow([
            ex.TextCellValue(s['fecha']?.toString() ?? ''),
            ex.TextCellValue(s['sintomas']?.toString() ?? ''),
            ex.TextCellValue(
                s['observaciones']?.toString() ?? ''),
          ]);
        }
        final sheetMed = excel['Medicación'];
        sheetMed.appendRow([
          ex.TextCellValue('Medicamento'),
          ex.TextCellValue('Dosis'),
          ex.TextCellValue('Hora'),
        ]);
        for (final m in medic) {
          sheetMed.appendRow([
            ex.TextCellValue(
                m['medicamento']?.toString() ?? ''),
            ex.TextCellValue(m['dosis']?.toString() ?? ''),
            ex.TextCellValue(m['hora']?.toString() ?? ''),
          ]);
        }
        break;
    }

    final bytes = excel.encode();
    if (bytes == null) return;
    final dir  = await getTemporaryDirectory();
    final file = File(
        '${dir.path}/reporte_${_tipoReporte}_${widget.idNino}.xlsx');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject:
      'Reporte ${_tituloReporte()} — ${widget.nombreNino}',
    );
  }

  // ── Helpers ────────────────────────────────────────────
  String _tituloReporte() {
    switch (_tipoReporte) {
      case 'pagos':        return 'Reporte de Pagos';
      case 'alimentacion': return 'Reporte de Alimentación';
      case 'salud':        return 'Reporte de Salud';
      default:             return 'Reporte';
    }
  }

  int _totalItems() {
    if (_tipoReporte == 'salud') {
      return ((_datos['salud']      as List?)?.length ?? 0) +
          ((_datos['medicacion'] as List?)?.length ?? 0);
    }
    return (_datos['items'] as List?)?.length ?? 0;
  }

  // ── UI ─────────────────────────────────────────────────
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
            const Text('Reportes',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            Text(widget.nombreNino,
                style: const TextStyle(
                    fontSize: 11, color: Colors.white70)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Comando IA ────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: const Color(0xFF6C63FF), width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome,
                          color: Color(0xFF6C63FF), size: 18),
                      SizedBox(width: 8),
                      Text('Consulta con IA',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF6C63FF))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _iaController,
                          decoration: InputDecoration(
                            hintText:
                            'Ej: pagos de este mes, salud de hoy...',
                            hintStyle: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12),
                            filled: true,
                            fillColor: const Color(0xFFF5F5F5),
                            border: OutlineInputBorder(
                              borderRadius:
                              BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding:
                            const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10),
                          ),
                          onSubmitted: _procesarComandoIA,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _procesarComandoIA(
                            _iaController.text),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFF6C63FF),
                            borderRadius:
                            BorderRadius.circular(10),
                          ),
                          child: _procesandoIA
                              ? const Padding(
                              padding: EdgeInsets.all(10),
                              child:
                              CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2))
                              : const Icon(
                              Icons.auto_awesome,
                              color: Colors.white,
                              size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ejemplos: "alimentación de esta semana" · "pagos del mes" · "salud de hoy"',
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Tipo de reporte ───────────────────────
            const Text('Tipo de reporte',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey)),
            const SizedBox(height: 8),
            Row(
              children: [
                _chipTipo('pagos', 'Pagos',
                    Icons.payment_outlined),
                const SizedBox(width: 8),
                _chipTipo('alimentacion', 'Alimentación',
                    Icons.restaurant_outlined),
                const SizedBox(width: 8),
                _chipTipo('salud', 'Salud',
                    Icons.monitor_heart_outlined),
              ],
            ),
            const SizedBox(height: 16),

            // ── Período ───────────────────────────────
            const Text('Período',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey)),
            const SizedBox(height: 8),
            Row(
              children: [
                _chipPeriodo('hoy', 'Hoy'),
                const SizedBox(width: 8),
                _chipPeriodo('semana', 'Esta semana'),
                const SizedBox(width: 8),
                _chipPeriodo('mes', 'Este mes'),
              ],
            ),
            const SizedBox(height: 20),

            // ── Botón generar ─────────────────────────
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _cargando ? null : _generarReporte,
                icon: _cargando
                    ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2))
                    : const Icon(Icons.analytics_outlined),
                label: Text(
                    _cargando ? 'Generando...' : 'Generar reporte'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Resultado ─────────────────────────────
            if (_generado) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.black12, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEEDFE),
                            borderRadius:
                            BorderRadius.circular(8),
                          ),
                          child: const Icon(
                              Icons.analytics_outlined,
                              color: Color(0xFF6C63FF),
                              size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(_tituloReporte(),
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight:
                                      FontWeight.w600)),
                              Text(
                                '${widget.nombreNino} · ${_totalItems()} registros',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildResumenDatos(),
                    const SizedBox(height: 16),

                    // Botones exportar
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _exportarPDF,
                            icon: const Icon(
                                Icons.picture_as_pdf,
                                size: 18),
                            label: const Text('Exportar PDF'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.redAccent,
                              side: const BorderSide(
                                  color: Colors.redAccent),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _exportarExcel,
                            icon: const Icon(
                                Icons.table_chart_outlined,
                                size: 18),
                            label: const Text('Exportar Excel'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor:
                              const Color(0xFF217346),
                              side: const BorderSide(
                                  color: Color(0xFF217346)),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResumenDatos() {
    switch (_tipoReporte) {
      case 'pagos':
        final items      = _datos['items'] as List? ?? [];
        final pagados    =
            items.where((p) => p['estado'] == 'pagado').length;
        final pendientes =
            items.where((p) => p['estado'] == 'pendiente').length;
        return Column(
          children: [
            _statRow('Total pagos', '${items.length}'),
            _statRow('Pagados', '$pagados',
                color: const Color(0xFF27500A)),
            _statRow('Pendientes', '$pendientes',
                color: const Color(0xFF854F0B)),
          ],
        );

      case 'alimentacion':
        final items = _datos['items'] as List? ?? [];
        return _statRow('Total registros', '${items.length}');

      case 'salud':
        final salud =
            (_datos['salud']      as List?)?.length ?? 0;
        final medic =
            (_datos['medicacion'] as List?)?.length ?? 0;
        return Column(
          children: [
            _statRow('Registros de salud', '$salud'),
            _statRow('Medicaciones', '$medic'),
          ],
        );

      default:
        return const SizedBox();
    }
  }

  Widget _statRow(String label, String valor,
      {Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 13, color: Colors.grey)),
            Text(valor,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color ?? const Color(0xFF2D2D2D))),
          ],
        ),
      );

  Widget _chipTipo(
      String valor, String label, IconData icono) {
    final sel = _tipoReporte == valor;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tipoReporte = valor),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: sel
                ? const Color(0xFF6C63FF)
                : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: sel
                  ? const Color(0xFF6C63FF)
                  : Colors.black12,
              width: sel ? 0 : 0.5,
            ),
          ),
          child: Column(
            children: [
              Icon(icono,
                  color: sel ? Colors.white : Colors.grey,
                  size: 20),
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      color:
                      sel ? Colors.white : Colors.grey,
                      fontWeight: sel
                          ? FontWeight.w600
                          : FontWeight.normal)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chipPeriodo(String valor, String label) {
    final sel = _periodo == valor;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _periodo = valor),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: sel
                ? const Color(0xFFEEEDFE)
                : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: sel
                  ? const Color(0xFF6C63FF)
                  : Colors.black12,
              width: 0.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: sel
                  ? const Color(0xFF6C63FF)
                  : Colors.grey,
              fontWeight: sel
                  ? FontWeight.w600
                  : FontWeight.normal,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}