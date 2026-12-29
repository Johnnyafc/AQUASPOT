// lib/features/asistencia_sitio/presentation/widgets/dialogos_alta_sector_camaronera.dart
//
// 📍 Diálogos de alta rápida de Sectores y Camaroneras desde la Evaluación Técnica.
// Implementación desacoplada, responsiva y sin dependencias directas de Firebase (Regla 11).

import 'package:flutter/material.dart';

import '../../../../core/mapa_rutas/domain/entities/ruta_calculada_entity.dart';
import '../../../../core/mapa_rutas/presentation/widgets/selector_ubicacion_ruta_dialog.dart';
import '../../domain/entities/sector_asistencia_entity.dart';
import '../../domain/services/sectores_asistencia_service.dart';

const Color _kTealAcento = Color(0xFF00695C);

String _fmtNum(double? d) =>
    d == null ? '' : (d % 1 == 0 ? d.toInt().toString() : d.toString());

/// Diálogo para crear un nuevo sector en la evaluación técnica.
class NuevoSectorAsistenciaDialog extends StatefulWidget {
  const NuevoSectorAsistenciaDialog({super.key});

  static Future<String?> mostrar(BuildContext context) {
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => const NuevoSectorAsistenciaDialog(),
    );
  }

  @override
  State<NuevoSectorAsistenciaDialog> createState() =>
      _NuevoSectorAsistenciaDialogState();
}

class _NuevoSectorAsistenciaDialogState
    extends State<NuevoSectorAsistenciaDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirmar() {
    final nombre = _controller.text.trim();
    if (nombre.isEmpty) {
      setState(() => _error = 'Ingrese el nombre del sector.');
      return;
    }
    Navigator.of(context).pop(nombre.toUpperCase());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.add_location_alt_outlined, color: _kTealAcento),
          SizedBox(width: 8),
          Text(
            'Nuevo sector',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ingrese el nombre del nuevo sector de asistencia técnica (ej. TAURA, CHURUTE):',
              style: TextStyle(fontSize: 13, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('campo_nombre_nuevo_sector'),
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Nombre del sector',
                hintText: 'Ej. TAURA',
                isDense: true,
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
              onSubmitted: (_) => _confirmar(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('btn_confirmar_crear_sector'),
          style: FilledButton.styleFrom(backgroundColor: _kTealAcento),
          onPressed: _confirmar,
          child: const Text('Crear sector'),
        ),
      ],
    );
  }
}

/// Diálogo para dar de alta una nueva camaronera con mapa, cálculo de ruta y comidas.
class NuevaCamaroneraAsistenciaDialog extends StatefulWidget {
  final String nombreSector;

  const NuevaCamaroneraAsistenciaDialog({
    super.key,
    required this.nombreSector,
  });

  static Future<CamaroneraAsistenciaEntity?> mostrar(
    BuildContext context, {
    required String nombreSector,
  }) {
    return showDialog<CamaroneraAsistenciaEntity>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) =>
          NuevaCamaroneraAsistenciaDialog(nombreSector: nombreSector),
    );
  }

  @override
  State<NuevaCamaroneraAsistenciaDialog> createState() =>
      _NuevaCamaroneraAsistenciaDialogState();
}

class _NuevaCamaroneraAsistenciaDialogState
    extends State<NuevaCamaroneraAsistenciaDialog> {
  final _nombreController = TextEditingController();
  final _kmIdaController = TextEditingController();
  final _peajesIdaController = TextEditingController();
  final _horasIdaController = TextEditingController();
  final _hotelController = TextEditingController();

  final _desayunosController = TextEditingController(text: '0');
  final _almuerzosController = TextEditingController(text: '0');
  final _meriendasController = TextEditingController(text: '0');

  bool _desayunoChip = false;
  bool _almuerzoChip = false;
  bool _meriendaChip = false;

  double? _latitud;
  double? _longitud;
  String? _direccionReferencia;
  String? _error;

  @override
  void dispose() {
    _nombreController.dispose();
    _kmIdaController.dispose();
    _peajesIdaController.dispose();
    _horasIdaController.dispose();
    _hotelController.dispose();
    _desayunosController.dispose();
    _almuerzosController.dispose();
    _meriendasController.dispose();
    super.dispose();
  }

  Future<void> _ubicarEnMapa() async {
    final destinoInicial = (_latitud != null && _longitud != null)
        ? CoordenadaGeo(
            latitud: _latitud!,
            longitud: _longitud!,
            etiqueta: _direccionReferencia,
          )
        : null;

    final ref = _nombreController.text.trim().isNotEmpty
        ? _nombreController.text.trim()
        : widget.nombreSector;

    final resultado = await SelectorUbicacionRutaDialog.mostrar(
      context,
      destinoInicial: destinoInicial,
      nombreReferenciaInicial: ref,
      titulo: 'Ubicar camaronera en ${widget.nombreSector}',
    );

    if (resultado != null && mounted) {
      setState(() {
        _kmIdaController.text = _fmtNum(resultado.kmIda);
        _peajesIdaController.text = resultado.peajesIda.toString();
        _horasIdaController.text =
            resultado.horasConduccionIda.toStringAsFixed(2);
        _latitud = resultado.latitud;
        _longitud = resultado.longitud;
        _direccionReferencia = resultado.direccionReferencia;

        if (_nombreController.text.trim().isEmpty &&
            resultado.nombreSugerido != null) {
          _nombreController.text = resultado.nombreSugerido!;
        }
      });
    }
  }

  void _onToggleDesayuno(bool v) {
    setState(() {
      _desayunoChip = v;
      if (v) {
        final cant =
            SectoresAsistenciaService.leerNumero(_desayunosController.text);
        if (cant == null || cant <= 0) {
          _desayunosController.text = '1';
        }
      } else {
        _desayunosController.text = '0';
      }
    });
  }

  void _onCambioCantidadDesayuno(String t) {
    final cant = SectoresAsistenciaService.leerNumero(t);
    setState(() {
      _desayunoChip = cant != null && cant > 0;
    });
  }

  void _onToggleAlmuerzo(bool v) {
    setState(() {
      _almuerzoChip = v;
      if (v) {
        final cant =
            SectoresAsistenciaService.leerNumero(_almuerzosController.text);
        if (cant == null || cant <= 0) {
          _almuerzosController.text = '1';
        }
      } else {
        _almuerzosController.text = '0';
      }
    });
  }

  void _onCambioCantidadAlmuerzo(String t) {
    final cant = SectoresAsistenciaService.leerNumero(t);
    setState(() {
      _almuerzoChip = cant != null && cant > 0;
    });
  }

  void _onToggleMerienda(bool v) {
    setState(() {
      _meriendaChip = v;
      if (v) {
        final cant =
            SectoresAsistenciaService.leerNumero(_meriendasController.text);
        if (cant == null || cant <= 0) {
          _meriendasController.text = '1';
        }
      } else {
        _meriendasController.text = '0';
      }
    });
  }

  void _onCambioCantidadMerienda(String t) {
    final cant = SectoresAsistenciaService.leerNumero(t);
    setState(() {
      _meriendaChip = cant != null && cant > 0;
    });
  }

  void _guardar() {
    final nombre = _nombreController.text.trim();
    if (nombre.isEmpty) {
      setState(() => _error = 'Ingrese el nombre de la camaronera.');
      return;
    }

    final kmIda = SectoresAsistenciaService.leerNumero(_kmIdaController.text);
    final peajesIda =
        SectoresAsistenciaService.leerNumero(_peajesIdaController.text);
    final horasIda =
        SectoresAsistenciaService.leerNumero(_horasIdaController.text);
    final hotel = SectoresAsistenciaService.leerNumero(_hotelController.text);
    final desayunos =
        SectoresAsistenciaService.leerNumero(_desayunosController.text) ?? 0.0;
    final almuerzos =
        SectoresAsistenciaService.leerNumero(_almuerzosController.text) ?? 0.0;
    final meriendas =
        SectoresAsistenciaService.leerNumero(_meriendasController.text) ?? 0.0;

    final id =
        '${SectoresAsistenciaService.slug(nombre)}_${DateTime.now().millisecondsSinceEpoch % 100000}';

    final camaronera = CamaroneraAsistencia(
      id: id,
      nombre: nombre,
      kmIdaVuelta: kmIda != null ? kmIda * 2 : null,
      minutosIdaVuelta: horasIda != null ? horasIda * 60 * 2 : null,
      peajes: peajesIda != null ? peajesIda * 2 : null,
      latitud: _latitud,
      longitud: _longitud,
      activa: true,
      kmIda: kmIda,
      peajesIda: peajesIda,
      horasConduccionIda: horasIda,
      hotelPorPersona: hotel,
      direccionReferencia: _direccionReferencia,
      desayunos: desayunos,
      almuerzos: almuerzos,
      meriendas: meriendas,
    );

    final errores = SectoresAsistenciaService.validarCamaronera(camaronera);
    if (errores.isNotEmpty) {
      setState(() => _error = errores.first);
      return;
    }

    Navigator.of(context).pop(camaronera);
  }

  InputDecoration _deco(String label, {String? prefijo, String? sufijo}) {
    return InputDecoration(
      labelText: label,
      prefixText: prefijo,
      suffixText: sufijo,
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  @override
  Widget build(BuildContext context) {
    const tecladoNum = TextInputType.numberWithOptions(decimal: true);

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.pin_drop_outlined, color: _kTealAcento),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Nueva camaronera · ${widget.nombreSector}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                key: const Key('btn_ubicar_mapa_camaronera'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kTealAcento,
                  side: const BorderSide(color: _kTealAcento, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: _ubicarEnMapa,
                icon: Icon(
                  _latitud != null ? Icons.pin_drop : Icons.map_outlined,
                ),
                label: Text(
                  _latitud != null
                      ? '📍 Ubicada (${_latitud!.toStringAsFixed(4)}, ${_longitud!.toStringAsFixed(4)}) - Recalcular'
                      : 'Ubicar en mapa y calcular ruta (desde Taller Durán)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('campo_nombre_camaronera'),
                controller: _nombreController,
                decoration: _deco('Nombre de la camaronera'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('campo_km_ida_camaronera'),
                      controller: _kmIdaController,
                      keyboardType: tecladoNum,
                      decoration: _deco('Km (ida)', sufijo: 'km'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      key: const Key('campo_horas_ida_camaronera'),
                      controller: _horasIdaController,
                      keyboardType: tecladoNum,
                      decoration: _deco('Horas conducción (ida)', sufijo: 'h'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('campo_peajes_ida_camaronera'),
                      controller: _peajesIdaController,
                      keyboardType: tecladoNum,
                      decoration: _deco('Peajes (ida)', prefijo: '\$ '),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      key: const Key('campo_hotel_camaronera'),
                      controller: _hotelController,
                      keyboardType: tecladoNum,
                      decoration: _deco('Hotel/persona (\$)', prefijo: '\$ '),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Comidas por defecto (sincronizadas 0 <-> 1):',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('Desayuno'),
                    selected: _desayunoChip,
                    onSelected: _onToggleDesayuno,
                    selectedColor: _kTealAcento.withValues(alpha: 0.2),
                  ),
                  FilterChip(
                    label: const Text('Almuerzo'),
                    selected: _almuerzoChip,
                    onSelected: _onToggleAlmuerzo,
                    selectedColor: _kTealAcento.withValues(alpha: 0.2),
                  ),
                  FilterChip(
                    label: const Text('Merienda'),
                    selected: _meriendaChip,
                    onSelected: _onToggleMerienda,
                    selectedColor: _kTealAcento.withValues(alpha: 0.2),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _desayunosController,
                      keyboardType: tecladoNum,
                      decoration: _deco('Desayunos'),
                      onChanged: _onCambioCantidadDesayuno,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _almuerzosController,
                      keyboardType: tecladoNum,
                      decoration: _deco('Almuerzos'),
                      onChanged: _onCambioCantidadAlmuerzo,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _meriendasController,
                      keyboardType: tecladoNum,
                      decoration: _deco('Meriendas'),
                      onChanged: _onCambioCantidadMerienda,
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('btn_guardar_nueva_camaronera'),
          style: FilledButton.styleFrom(backgroundColor: _kTealAcento),
          onPressed: _guardar,
          child: const Text('Guardar camaronera'),
        ),
      ],
    );
  }
}
