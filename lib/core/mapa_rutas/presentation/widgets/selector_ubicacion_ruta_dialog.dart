// lib/core/mapa_rutas/presentation/widgets/selector_ubicacion_ruta_dialog.dart
//
// Modal interactivo reutilizable con FlutterMap:
// - Alterna entre vista Satelital (Esri World Imagery) y Mapa de Calles (OpenStreetMap).
// - Pin fijo del Taller Aquaspot Durán como origen.
// - Búsqueda de localidades en Ecuador para centrar rápidamente el mapa.
// - Al tocar el mapa, ubica la camaronera, calcula la ruta por carretera con OSRM,
//   dibuja la polilínea, detecta los peajes atravesados y muestra km, tiempo y casetas.
// - Retorna la RutaCalculadaEntity para auto-rellenar los campos en la vista padre.

import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../data/services/osrm_ruta_service.dart';
import '../../domain/entities/ruta_calculada_entity.dart';

const Color _kTealAcento = Color(0xFF00695C);
const Color _kAzulRuta = Color(0xFF1565C0);

/// CRS EPSG:3857 optimizado para región acotada (Ecuador):
/// Desactiva `replicatesWorldLongitude` para que `DiscreteTileRange.contains`
/// ejecute comparación entera O(1) (`_bounds.contains`) en lugar de bucles `while`
/// de módulo cruzado entre niveles de zoom durante ráfagas de rueda de mouse.
class _Epsg3857SinReplicacion extends Epsg3857 {
  const _Epsg3857SinReplicacion();

  @override
  bool get replicatesWorldLongitude => false;
}

class SelectorUbicacionRutaDialog extends StatefulWidget {
  final CoordenadaGeo origen;
  final CoordenadaGeo? destinoInicial;
  final String? nombreReferenciaInicial;
  final String titulo;
  final OsrmRutaService? osrmService;

  const SelectorUbicacionRutaDialog({
    super.key,
    this.origen = CoordenadaGeo.tallerAquaspotDuran,
    this.destinoInicial,
    this.nombreReferenciaInicial,
    this.titulo = 'Ubicar Camaronera y Calcular Ruta',
    this.osrmService,
  });

  /// Abre el diálogo modal y retorna la ruta calculada seleccionada por el usuario.
  static Future<RutaCalculadaEntity?> mostrar(
    BuildContext context, {
    CoordenadaGeo origen = CoordenadaGeo.tallerAquaspotDuran,
    CoordenadaGeo? destinoInicial,
    String? nombreReferenciaInicial,
    String titulo = 'Ubicar Camaronera y Calcular Ruta',
    OsrmRutaService? osrmService,
  }) {
    return showDialog<RutaCalculadaEntity>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => SelectorUbicacionRutaDialog(
        origen: origen,
        destinoInicial: destinoInicial,
        nombreReferenciaInicial: nombreReferenciaInicial,
        titulo: titulo,
        osrmService: osrmService,
      ),
    );
  }

  @override
  State<SelectorUbicacionRutaDialog> createState() =>
      _SelectorUbicacionRutaDialogState();
}

class _SelectorUbicacionRutaDialogState
    extends State<SelectorUbicacionRutaDialog> {
  late final MapController _mapController;
  late final OsrmRutaService _osrmService;
  late CoordenadaGeo _origen;
  CoordenadaGeo? _destino;
  RutaCalculadaEntity? _rutaCalculada;

  bool _modoSatelite = true;
  bool _calculandoRuta = false;
  bool _buscando = false;

  final TextEditingController _busquedaController = TextEditingController();
  List<CoordenadaGeo> _sugerencias = [];
  Timer? _debounceBusqueda;
  DateTime _ultimoZoomRueda = DateTime.fromMillisecondsSinceEpoch(0);
  late final TileProvider _tileProvider = NetworkTileProvider(
    silenceExceptions: true,
  );
  late final TileUpdateTransformer _tileUpdateTransformer =
      TileUpdateTransformers.debounce(const Duration(milliseconds: 120));

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent) {
      final ahora = DateTime.now();
      if (ahora.difference(_ultimoZoomRueda).inMilliseconds < 120) {
        return; // Ignora ráfagas intermedias al girar rápido la rueda del mouse
      }
      _ultimoZoomRueda = ahora;
      final delta = event.scrollDelta.dy < 0 ? 1.0 : -1.0;
      final actual = _mapController.camera.zoom;
      final nuevo = (actual + delta).roundToDouble().clamp(6.0, 20.0);
      if (nuevo != actual) {
        _mapController.move(_mapController.camera.center, nuevo);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _osrmService = widget.osrmService ?? OsrmRutaService();
    _origen = widget.origen;
    _destino = widget.destinoInicial;

    if (widget.nombreReferenciaInicial != null &&
        widget.nombreReferenciaInicial!.trim().isNotEmpty) {
      _busquedaController.text = widget.nombreReferenciaInicial!.trim();
    }

    if (_destino != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _calcularRutaParaDestino(_destino!);
      });
    }
  }

  @override
  void dispose() {
    _debounceBusqueda?.cancel();
    _busquedaController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _calcularRutaParaDestino(CoordenadaGeo destino) async {
    setState(() {
      _destino = destino;
      _calculandoRuta = true;
    });

    try {
      final ruta = await _osrmService.calcularRuta(
        origen: _origen,
        destino: destino,
      );

      if (mounted) {
        setState(() {
          _rutaCalculada = ruta;
          _calculandoRuta = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _calculandoRuta = false;
        });
      }
    }
  }

  void _onTapMapa(TapPosition tapPosition, LatLng point) {
    final nuevaCoordenada = CoordenadaGeo(
      latitud: point.latitude,
      longitud: point.longitude,
    );
    _calcularRutaParaDestino(nuevaCoordenada);
  }

  void _onBusquedaChanged(String texto) {
    _debounceBusqueda?.cancel();
    final q = texto.trim();
    if (q.length < 3) {
      setState(() => _sugerencias = []);
      return;
    }

    _debounceBusqueda = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _buscando = true);
      final resultados = await _osrmService.buscarLugaresEcuador(q);
      if (mounted) {
        setState(() {
          _sugerencias = resultados;
          _buscando = false;
        });
      }
    });
  }

  void _seleccionarSugerencia(CoordenadaGeo lugar) {
    setState(() {
      _sugerencias = [];
      _busquedaController.text = lugar.etiqueta ?? '';
    });
    _mapController.move(LatLng(lugar.latitud, lugar.longitud), 13.0);
    _calcularRutaParaDestino(lugar);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final anchoDialogo = (size.width * 0.92).clamp(320.0, 960.0);
    final altoDialogo = (size.height * 0.88).clamp(480.0, 720.0);

    final LatLng centroInicial = _destino != null
        ? LatLng(_destino!.latitud, _destino!.longitud)
        : LatLng(_origen.latitud, _origen.longitud);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: anchoDialogo,
        height: altoDialogo,
        child: Column(
          children: [
            // 1. Cabecera
            _buildCabecera(),

            // 2. Buscador rápido
            _buildBarraBusqueda(),

            // 3. Lienzo FlutterMap con sugerencias flotantes
            Expanded(
              child: Stack(
                children: [
                  Listener(
                    onPointerSignal: _onPointerSignal,
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        crs: const _Epsg3857SinReplicacion(),
                        initialCenter: centroInicial,
                        initialZoom: _destino != null ? 12.0 : 10.0,
                        minZoom: 6.0,
                        maxZoom: 20.0,
                        interactionOptions: const InteractionOptions(
                          flags:
                              InteractiveFlag.all &
                              ~InteractiveFlag.rotate &
                              ~InteractiveFlag.scrollWheelZoom &
                              ~InteractiveFlag.doubleTapDragZoom,
                        ),
                        onTap: _onTapMapa,
                      ),
                      children: [
                        // 1 sola capa unificada (Satélite Híbrido con etiquetas o Calles)
                        TileLayer(
                          urlTemplate: _modoSatelite
                              ? 'https://{s}.google.com/vt/lyrs=y&hl=es&x={x}&y={y}&z={z}'
                              : 'https://{s}.google.com/vt/lyrs=m&hl=es&x={x}&y={y}&z={z}',
                          subdomains: const ['mt0', 'mt1', 'mt2', 'mt3'],
                          tileProvider: _tileProvider,
                          tileDisplay: const TileDisplay.instantaneous(),
                          tileUpdateTransformer: _tileUpdateTransformer,
                          evictErrorTileStrategy:
                              EvictErrorTileStrategy.notVisibleRespectMargin,
                          minZoom: 6,
                          maxNativeZoom: 19,
                          maxZoom: 20,
                          keepBuffer: 1,
                          panBuffer: 0,
                          userAgentPackageName: 'com.aquaspot.postventa',
                        ),

                        // Polilínea de ruta calculada
                        if (_rutaCalculada != null &&
                            _rutaCalculada!.polilinea.isNotEmpty)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: _rutaCalculada!.polilinea
                                    .map((c) => LatLng(c.latitud, c.longitud))
                                    .toList(),
                                color: _kAzulRuta,
                                strokeWidth: 4.5,
                              ),
                            ],
                          ),

                        // Marcadores (Origen, Destino y Peajes)
                        MarkerLayer(
                          markers: [
                            // Origen fijo (Taller Aquaspot Durán)
                            Marker(
                              point: LatLng(_origen.latitud, _origen.longitud),
                              width: 44,
                              height: 44,
                              child: const Tooltip(
                                message: 'Taller Aquaspot Durán (Origen)',
                                child: CircleAvatar(
                                  backgroundColor: _kTealAcento,
                                  child: Icon(
                                    Icons.precision_manufacturing,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),

                            // Destino seleccionado (Camaronera)
                            if (_destino != null)
                              Marker(
                                point: LatLng(
                                  _destino!.latitud,
                                  _destino!.longitud,
                                ),
                                width: 46,
                                height: 46,
                                alignment: Alignment.topCenter,
                                child: const Tooltip(
                                  message: 'Camaronera (Destino)',
                                  child: Icon(
                                    Icons.location_on,
                                    color: Colors.redAccent,
                                    size: 44,
                                  ),
                                ),
                              ),

                            // Casetas de peaje detectadas en la ruta
                            if (_rutaCalculada != null)
                              ..._rutaCalculada!.peajesDetectadosIda.map((
                                peaje,
                              ) {
                                return Marker(
                                  point: LatLng(peaje.latitud, peaje.longitud),
                                  width: 34,
                                  height: 34,
                                  child: Tooltip(
                                    message: '${peaje.nombre} (${peaje.via})',
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.amber.shade700,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Colors.black26,
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.toll,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Sugerencias desplegables de búsqueda
                  if (_sugerencias.isNotEmpty)
                    Positioned(
                      top: 8,
                      left: 16,
                      right: 16,
                      child: Material(
                        elevation: 4,
                        color: Colors.white,
                        clipBehavior: Clip.antiAlias,
                        borderRadius: BorderRadius.circular(10),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 220),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            itemCount: _sugerencias.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = _sugerencias[index];
                              return ListTile(
                                dense: true,
                                leading: const Icon(
                                  Icons.place,
                                  color: _kTealAcento,
                                  size: 20,
                                ),
                                title: Text(
                                  item.etiqueta ?? '',
                                  style: const TextStyle(fontSize: 13),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () => _seleccionarSugerencia(item),
                              );
                            },
                          ),
                        ),
                      ),
                    ),

                  // Overlay de cálculo
                  if (_calculandoRuta)
                    Positioned(
                      top: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Calculando ruta y peajes...',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Botones flotantes de control de zoom (+ y -)
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: Material(
                      elevation: 3,
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white,
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            key: const Key('btn_mapa_zoom_in'),
                            onTap: () {
                              final actual = _mapController.camera.zoom;
                              final nuevo = (actual + 1.0).clamp(6.0, 20.0);
                              _mapController.move(
                                _mapController.camera.center,
                                nuevo,
                              );
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.add,
                                size: 20,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          const Divider(height: 1, thickness: 1),
                          InkWell(
                            key: const Key('btn_mapa_zoom_out'),
                            onTap: () {
                              final actual = _mapController.camera.zoom;
                              final nuevo = (actual - 1.0).clamp(6.0, 20.0);
                              _mapController.move(
                                _mapController.camera.center,
                                nuevo,
                              );
                            },
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.remove,
                                size: 20,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 4. Panel Inferior con Métricas y Botón de confirmación
            _buildPanelInferior(),
          ],
        ),
      ),
    );
  }

  Widget _buildCabecera() {
    return Container(
      color: _kTealAcento,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.map, color: Colors.white, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.titulo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Origen fijo: Taller Aquaspot Durán • Toca el mapa para ubicar la camaronera',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          // Alternar Satélite / Calles
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => setState(() => _modoSatelite = true),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _modoSatelite ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.satellite_alt,
                          size: 16,
                          color: _modoSatelite ? _kTealAcento : Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Satélite',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _modoSatelite ? _kTealAcento : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => _modoSatelite = false),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: !_modoSatelite ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.map_outlined,
                          size: 16,
                          color: !_modoSatelite ? _kTealAcento : Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Calles',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: !_modoSatelite ? _kTealAcento : Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            tooltip: 'Cerrar',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildBarraBusqueda() {
    return Container(
      color: Colors.grey.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _busquedaController,
              onChanged: _onBusquedaChanged,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText:
                    'Buscar cantón, parroquia o sector en Ecuador (ej. Taura, Naranjal, Balao)...',
                hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: _kTealAcento,
                ),
                suffixIcon: _buscando
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : (_busquedaController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _busquedaController.clear();
                                setState(() => _sugerencias = []);
                              },
                            )
                          : null),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filledTonal(
            icon: const Icon(Icons.my_location, size: 20),
            tooltip: 'Centrar en Taller Durán',
            onPressed: () {
              _mapController.move(
                LatLng(_origen.latitud, _origen.longitud),
                11.0,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPanelInferior() {
    final r = _rutaCalculada;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade300)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: r == null
          ? Row(
              children: [
                Icon(Icons.touch_app_outlined, color: Colors.grey.shade700),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _destino == null
                        ? 'Toca cualquier punto en el mapa para ubicar la camaronera y trazar la ruta.'
                        : 'Calculando ruta vial y peajes...',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // Badge Km
                      _badgeMetrica(
                        icon: Icons.alt_route,
                        color: _kAzulRuta,
                        titulo: 'Distancia (Ida y vuelta)',
                        valor: '${r.kmIdaVuelta.toStringAsFixed(1)} km',
                        subtitulo: '(${r.kmIda.toStringAsFixed(1)} km / tramo)',
                      ),

                      // Badge Tiempo
                      _badgeMetrica(
                        icon: Icons.timer_outlined,
                        color: Colors.green.shade700,
                        titulo: 'Tiempo (Ida y vuelta)',
                        valor: '${r.minutosIdaVuelta.toInt()} min',
                        subtitulo:
                            '(${r.horasIdaVuelta.toStringAsFixed(2)} h sugeridas)',
                      ),

                      // Badge Peajes
                      _badgeMetrica(
                        icon: Icons.toll,
                        color: Colors.amber.shade800,
                        titulo: 'Peajes (Ida y vuelta)',
                        valor: '${r.totalPeajesIdaVuelta}',
                        subtitulo: r.peajesDetectadosIda.isEmpty
                            ? '(Ruta sin peajes)'
                            : '(${r.peajesDetectadosIda.map((p) => p.nombre).join(', ')})',
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(r),
                  icon: const Icon(Icons.check, size: 20),
                  label: const Text('Usar estos valores'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kTealAcento,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _badgeMetrica({
    required IconData icon,
    required Color color,
    required String titulo,
    required String valor,
    required String subtitulo,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                valor,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                subtitulo,
                style: TextStyle(fontSize: 10, color: Colors.grey.shade700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
