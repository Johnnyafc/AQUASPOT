// lib/features/asistencia_sitio/presentation/pages/sectores_viaticos_page.dart
//
// 📍 SECTORES Y VIÁTICOS (menú → Catálogos y Planes, supervisor y admin):
// por equipo (Cosechadora, Contador), los sectores con sus camaroneras y las
// tarifas de asistencia en sitio. Agregar, editar y activar / desactivar
// (no se borra nada). Se actualiza en tiempo real. Solo dibuja: el estado
// está en SectoresAsistenciaCubit y las reglas en SectoresAsistenciaService.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/enum/rol_usuario.dart';
import '../../../../injection_container.dart' as di;
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../../core/mapa_rutas/domain/entities/ruta_calculada_entity.dart';
import '../../../../core/mapa_rutas/presentation/widgets/selector_ubicacion_ruta_dialog.dart';
import '../../domain/entities/sector_asistencia_entity.dart';
import '../../domain/entities/tarifas_asistencia_entity.dart';
import '../../domain/services/sectores_asistencia_service.dart';
import '../bloc/sectores_asistencia_cubit.dart';

typedef _S = SectoresAsistenciaService;

const _color = Color(0xFF00695C);
const _fondo = Color(0xFFF4F7F6);

String _numero(double? v) {
  if (v == null || v.isNaN) return '';
  return v % 1 == 0 ? v.toInt().toString() : v.toString();
}

({String nombre, RolUsuario rol}) _usuario(BuildContext context) {
  final auth = context.read<AuthBloc>().state;
  if (auth is Authenticated) return (nombre: auth.usuario.nombre, rol: auth.usuario.rol);
  return (nombre: 'SISTEMA', rol: RolUsuario.desconocido);
}

InputDecoration _deco(String etiqueta, {String? sufijo, String? ayuda}) => InputDecoration(
      labelText: etiqueta,
      suffixText: sufijo,
      helperText: ayuda,
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );

const _teclado = TextInputType.numberWithOptions(decimal: true);

class SectoresViaticosPage extends StatelessWidget {
  const SectoresViaticosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<SectoresAsistenciaCubit>()..iniciar(),
      child: const _Vista(),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista();

  @override
  Widget build(BuildContext context) {
    return BlocListener<SectoresAsistenciaCubit, SectoresAsistenciaState>(
      listenWhen: (a, b) => a.aviso != b.aviso && b.mensaje.isNotEmpty,
      listener: (context, s) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.mensaje), backgroundColor: s.mensajeEsError ? Colors.red : _color),
      ),
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: _fondo,
          appBar: AppBar(
            title: const Text('Sectores y viáticos'),
            backgroundColor: _color,
            foregroundColor: Colors.white,
            bottom: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
              tabs: [
                Tab(icon: Icon(Icons.place_outlined), text: 'Sectores'),
                Tab(icon: Icon(Icons.payments_outlined), text: 'Tarifas'),
              ],
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                children: [
                  const _SelectorEquipo(),
                  Expanded(
                    child: BlocBuilder<SectoresAsistenciaCubit, SectoresAsistenciaState>(
                      buildWhen: (a, b) => a.equipo != b.equipo,
                      builder: (context, s) => TabBarView(children: [
                        const _TabSectores(),
                        _TabTarifas(key: ValueKey('tarifas_${s.equipo}')),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectorEquipo extends StatelessWidget {
  const _SelectorEquipo();

  @override
  Widget build(BuildContext context) {
    final equipo = context.select((SectoresAsistenciaCubit c) => c.state.equipo);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in _S.equipos)
            ChoiceChip(
              label: Text(e),
              selected: e == equipo,
              onSelected: (_) => context.read<SectoresAsistenciaCubit>().elegirEquipo(e),
            ),
        ]),
      ),
    );
  }
}

// ============================================================== SECTORES
class _TabSectores extends StatelessWidget {
  const _TabSectores();

  Future<void> _abrirEditor(BuildContext context, SectorAsistencia s) {
    final cubit = context.read<SectoresAsistenciaCubit>();
    return Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => BlocProvider.value(value: cubit, child: _EditorSector(inicial: s)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final u = _usuario(context);
    final puede = _S.puedeAdministrar(u.rol);
    return BlocBuilder<SectoresAsistenciaCubit, SectoresAsistenciaState>(
      buildWhen: (a, b) =>
          a.sectores != b.sectores || a.carga != b.carga || a.incluirInactivos != b.incluirInactivos || a.guardando != b.guardando,
      builder: (context, s) {
        final cubit = context.read<SectoresAsistenciaCubit>();
        if (s.carga == CargaSectores.cargando) return const Center(child: CircularProgressIndicator());
        if (s.carga == CargaSectores.error) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(s.errorCarga, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                TextButton(onPressed: () => cubit.elegirEquipo(s.equipo, forzar: true), child: const Text('Reintentar')),
              ]),
            ),
          );
        }
        final visibles = s.visibles;
        final inactivos = s.sectores.where((x) => !x.activo).length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (puede)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _color),
                    onPressed: () => _abrirEditor(context, cubit.nuevo()),
                    icon: const Icon(Icons.add),
                    label: const Text('Nuevo sector'),
                  ),
                FilterChip(
                  label: Text('Mostrar inactivos ($inactivos)'),
                  selected: s.incluirInactivos,
                  onSelected: cubit.mostrarInactivos,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (visibles.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text('${s.equipo} aún no tiene sectores${puede ? '. Agrega el primero con "Nuevo sector".' : '.'}',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade700)),
              ),
            for (final x in visibles)
              _TarjetaSector(
                sector: x,
                puede: puede && !s.guardando,
                onAbrir: () => _abrirEditor(context, x),
                onActivo: (v) => cubit.cambiarActivo(x, v, usuarioNombre: u.nombre, rol: u.rol),
              ),
          ],
        );
      },
    );
  }
}

class _TarjetaSector extends StatelessWidget {
  final SectorAsistencia sector;
  final bool puede;
  final VoidCallback onAbrir;
  final ValueChanged<bool> onActivo;

  const _TarjetaSector({required this.sector, required this.puede, required this.onAbrir, required this.onActivo});

  @override
  Widget build(BuildContext context) {
    final v = sector.valores;
    final datos = [
      '${sector.camaronerasActivas.length} camaronera(s)',
      if (v.horasViaje != null) '${_numero(v.horasViaje)} h viaje',
      if (v.km != null) '${_numero(v.km)} km',
      if (v.diasVehiculo != null) '${_numero(v.diasVehiculo)} día(s) camioneta',
    ].join(' · ');
    return Opacity(
      opacity: sector.activo ? 1 : 0.55,
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          onTap: onAbrir,
          leading: CircleAvatar(
            backgroundColor: _color.withValues(alpha: 0.12),
            child: Text('${sector.orden}', style: const TextStyle(color: _color, fontWeight: FontWeight.bold)),
          ),
          title: Text(sector.activo ? sector.nombre : '${sector.nombre} (inactivo)',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text([if (sector.descripcion.isNotEmpty) sector.descripcion, datos].join('\n')),
          isThreeLine: sector.descripcion.isNotEmpty,
          trailing: Switch(value: sector.activo, onChanged: puede ? onActivo : null),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------- Editor de sector
class _EditorSector extends StatefulWidget {
  final SectorAsistencia inicial;
  const _EditorSector({required this.inicial});

  @override
  State<_EditorSector> createState() => _EditorSectorState();
}

class _EditorSectorState extends State<_EditorSector> {
  late final _nombre = TextEditingController(text: widget.inicial.nombre);
  late final _descripcion = TextEditingController(text: widget.inicial.descripcion);
  late final _orden = TextEditingController(text: '${widget.inicial.orden}');
  late final _notas = TextEditingController(text: widget.inicial.notas.join('\n'));
  late final Map<String, TextEditingController> _valores = {
    'horasViaje': TextEditingController(text: _numero(widget.inicial.valores.horasViaje)),
    'desayunos': TextEditingController(text: _numero(widget.inicial.valores.desayunos)),
    'almuerzos': TextEditingController(text: _numero(widget.inicial.valores.almuerzos)),
    'meriendas': TextEditingController(text: _numero(widget.inicial.valores.meriendas)),
    'peajes': TextEditingController(text: _numero(widget.inicial.valores.peajes)),
    'diasVehiculo': TextEditingController(text: _numero(widget.inicial.valores.diasVehiculo)),
    'km': TextEditingController(text: _numero(widget.inicial.valores.km)),
  };
  static const Map<String, (String, String?)> _etiquetas = {
    'horasViaje': ('Horas de viaje', 'h'),
    'desayunos': ('Desayunos', null),
    'almuerzos': ('Almuerzos', null),
    'meriendas': ('Meriendas', null),
    'peajes': ('Peajes', null),
    'diasVehiculo': ('Días de camioneta', null),
    'km': ('Km ida y vuelta', 'km'),
  };
  late ComidasPorDefecto _comidas = widget.inicial.comidas;
  late List<CamaroneraAsistencia> _camaroneras = [...widget.inicial.camaroneras];

  @override
  void dispose() {
    for (final c in [_nombre, _descripcion, _orden, _notas, ..._valores.values]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _v(String k) => _S.leerNumero(_valores[k]!.text);

  void _onCheckComida(String tipo, bool marcado) {
    final key = tipo.endsWith('s') ? tipo : '${tipo}s';
    final res = _S.alCambiarCheckComida(
      comidasActuales: _comidas,
      tipo: tipo,
      marcado: marcado,
      cantidadActual: _v(key),
    );
    setState(() {
      _comidas = res.comidas;
      _valores[key]!.text = _numero(res.cantidad);
    });
  }

  SectorAsistencia _armar() => widget.inicial.copyWith(
        nombre: _nombre.text,
        descripcion: _descripcion.text,
        orden: int.tryParse(_orden.text.trim()) ?? -1,
        camaroneras: _camaroneras,
        valores: ValoresSector(
          horasViaje: _v('horasViaje'),
          desayunos: _v('desayunos'),
          almuerzos: _v('almuerzos'),
          meriendas: _v('meriendas'),
          peajes: _v('peajes'),
          diasVehiculo: _v('diasVehiculo'),
          km: _v('km'),
        ),
        comidas: _comidas,
        notas: _notas.text.split('\n'),
      );

  Future<void> _guardar() async {
    final u = _usuario(context);
    final ok = await context.read<SectoresAsistenciaCubit>().guardarSector(_armar(), usuarioNombre: u.nombre, rol: u.rol);
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _calcularSectorConMapa() async {
    final ruta = await SelectorUbicacionRutaDialog.mostrar(
      context,
      titulo: 'Calcular valores del sector con mapa',
    );
    if (ruta != null && mounted) {
      setState(() {
        final horas = ruta.minutosIdaVuelta / 60.0;
        _valores['horasViaje']!.text = _numero(horas);
        _valores['km']!.text = _numero(ruta.kmIdaVuelta);
        _valores['peajes']!.text = _numero(ruta.totalPeajesIdaVuelta.toDouble());
        final dias = _valores['diasVehiculo']!.text.trim();
        if (dias.isEmpty || dias == '0') {
          _valores['diasVehiculo']!.text = '1';
        }
      });
    }
  }

  Future<void> _editarCamaronera([int? i]) async {
    final c = await showDialog<CamaroneraAsistencia>(
      context: context,
      builder: (_) => _DialogoCamaronera(inicial: i == null ? null : _camaroneras[i]),
    );
    if (c == null || !mounted) return;
    setState(() {
      _camaroneras = [..._camaroneras];
      if (i == null) {
        _camaroneras.add(c);
      } else {
        _camaroneras[i] = c;
      }
      if (_valores['km']!.text.trim().isEmpty && c.kmIdaVuelta != null) {
        _valores['km']!.text = _numero(c.kmIdaVuelta);
      }
      final horas = _S.horasSugeridas(c);
      if (_valores['horasViaje']!.text.trim().isEmpty && horas != null) {
        _valores['horasViaje']!.text = _numero(horas);
      }
      if (_valores['peajes']!.text.trim().isEmpty && c.peajes != null) {
        _valores['peajes']!.text = _numero(c.peajes);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final puede = _S.puedeAdministrar(_usuario(context).rol);
    final guardando = context.select((SectoresAsistenciaCubit c) => c.state.guardando);
    final nuevo = widget.inicial.esNuevo;
    return Scaffold(
      backgroundColor: _fondo,
      appBar: AppBar(
        title: Text(nuevo ? 'Nuevo sector · ${widget.inicial.equipo}' : widget.inicial.nombre),
        backgroundColor: _color,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              TextField(
                controller: _nombre,
                readOnly: !puede,
                decoration: _deco('Nombre del sector', ayuda: nuevo ? 'Ej. SECTOR H' : null),
              ),
              const SizedBox(height: 12),
              TextField(controller: _descripcion, readOnly: !puede, decoration: _deco('Descripción (zona)')),
              const SizedBox(height: 12),
              SizedBox(
                width: 160,
                child: TextField(
                  controller: _orden,
                  readOnly: !puede,
                  keyboardType: TextInputType.number,
                  decoration: _deco('Orden en la lista'),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const _Titulo('Valores por defecto del sector'),
                  if (puede)
                    TextButton.icon(
                      onPressed: _calcularSectorConMapa,
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Calcular con el mapa'),
                    ),
                ],
              ),
              Wrap(spacing: 12, runSpacing: 12, children: [
                for (final e in _etiquetas.entries)
                  SizedBox(
                    width: 165,
                    child: TextField(
                      controller: _valores[e.key],
                      readOnly: !puede,
                      keyboardType: _teclado,
                      decoration: _deco(e.value.$1, sufijo: e.value.$2),
                      onChanged: (val) {
                        if (['desayunos', 'almuerzos', 'meriendas'].contains(e.key)) {
                          setState(() {
                            _comidas = _S.alCambiarCantidadComida(
                              comidasActuales: _comidas,
                              tipo: e.key,
                              nuevaCantidad: _S.leerNumero(val),
                            );
                          });
                        }
                      },
                    ),
                  ),
              ]),
              const SizedBox(height: 16),
              const _Titulo('Comidas marcadas por defecto (por técnico y por día)'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilterChip(
                  label: const Text('Desayuno'),
                  selected: _comidas.desayuno,
                  onSelected: puede ? (v) => _onCheckComida('desayuno', v) : null,
                ),
                FilterChip(
                  label: const Text('Almuerzo'),
                  selected: _comidas.almuerzo,
                  onSelected: puede ? (v) => _onCheckComida('almuerzo', v) : null,
                ),
                FilterChip(
                  label: const Text('Merienda'),
                  selected: _comidas.merienda,
                  onSelected: puede ? (v) => _onCheckComida('merienda', v) : null,
                ),
              ]),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _Titulo('Camaroneras (${_camaroneras.where((c) => c.activa).length} activas)'),
                  if (puede)
                    TextButton.icon(
                      onPressed: () => _editarCamaronera(),
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar camaronera'),
                    ),
                ],
              ),
              if (_camaroneras.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('Sin camaroneras.', style: TextStyle(color: Colors.grey.shade700)),
                ),
              for (var i = 0; i < _camaroneras.length; i++)
                _FilaCamaronera(
                  c: _camaroneras[i],
                  puede: puede,
                  onEditar: () => _editarCamaronera(i),
                  onActiva: (v) => setState(() {
                    _camaroneras = [..._camaroneras];
                    _camaroneras[i] = _camaroneras[i].copyWith(activa: v);
                  }),
                ),
              const SizedBox(height: 20),
              TextField(
                controller: _notas,
                readOnly: !puede,
                minLines: 2,
                maxLines: 5,
                decoration: _deco('Notas (una por línea)'),
              ),
              const SizedBox(height: 24),
              if (puede)
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _color, minimumSize: const Size.fromHeight(48)),
                  onPressed: guardando ? null : _guardar,
                  icon: guardando
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined),
                  label: Text(nuevo ? 'Crear sector' : 'Guardar cambios'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  final String texto;
  const _Titulo(this.texto);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(texto, style: const TextStyle(fontWeight: FontWeight.bold, color: _color)),
      );
}

class _FilaCamaronera extends StatelessWidget {
  final CamaroneraAsistencia c;
  final bool puede;
  final VoidCallback onEditar;
  final ValueChanged<bool> onActiva;

  const _FilaCamaronera({required this.c, required this.puede, required this.onEditar, required this.onActiva});

  @override
  Widget build(BuildContext context) {
    final horas = _S.horasSugeridas(c);
    final datos = [
      if (c.tieneCoordenadas) '📍 Ubicada',
      if (c.kmIdaVuelta != null) '${_numero(c.kmIdaVuelta)} km',
      if (c.minutosIdaVuelta != null) '${_numero(c.minutosIdaVuelta)} min${horas != null ? ' (${_numero(horas)} h)' : ''}',
      'peajes: ${c.peajes == null ? '—' : _numero(c.peajes)}',
    ].join(' · ');
    return Opacity(
      opacity: c.activa ? 1 : 0.55,
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          dense: true,
          onTap: puede ? onEditar : null,
          title: Text(c.activa ? c.nombre : '${c.nombre} (inactiva)'),
          subtitle: Text(datos),
          trailing: Switch(value: c.activa, onChanged: puede ? onActiva : null),
        ),
      ),
    );
  }
}

class _DialogoCamaronera extends StatefulWidget {
  final CamaroneraAsistencia? inicial;
  const _DialogoCamaronera({this.inicial});

  @override
  State<_DialogoCamaronera> createState() => _DialogoCamaroneraState();
}

class _DialogoCamaroneraState extends State<_DialogoCamaronera> {
  late final _nombre = TextEditingController(text: widget.inicial?.nombre ?? '');
  late final _km = TextEditingController(text: _numero(widget.inicial?.kmIdaVuelta));
  late final _min = TextEditingController(text: _numero(widget.inicial?.minutosIdaVuelta));
  late final _peajes = TextEditingController(text: _numero(widget.inicial?.peajes));
  double? _latitud;
  double? _longitud;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _latitud = widget.inicial?.latitud;
    _longitud = widget.inicial?.longitud;
  }

  @override
  void dispose() {
    for (final c in [_nombre, _km, _min, _peajes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _ubicarEnMapa() async {
    final inicial = (_latitud != null && _longitud != null)
        ? CoordenadaGeo(latitud: _latitud!, longitud: _longitud!)
        : null;
    final ruta = await SelectorUbicacionRutaDialog.mostrar(
      context,
      destinoInicial: inicial,
      titulo: 'Ubicar camaronera: ${_nombre.text.trim().isEmpty ? "Nueva" : _nombre.text.trim()}',
    );
    if (ruta != null && mounted) {
      setState(() {
        _km.text = _numero(ruta.kmIdaVuelta);
        _min.text = ruta.minutosIdaVuelta.round().toString();
        _peajes.text = _numero(ruta.totalPeajesIdaVuelta.toDouble());
        _latitud = ruta.destino.latitud;
        _longitud = ruta.destino.longitud;
      });
    }
  }

  void _aceptar() {
    final c = CamaroneraAsistencia(
      nombre: _nombre.text.trim(),
      kmIdaVuelta: _S.leerNumero(_km.text),
      minutosIdaVuelta: _S.leerNumero(_min.text),
      peajes: _S.leerNumero(_peajes.text),
      latitud: _latitud,
      longitud: _longitud,
      activa: widget.inicial?.activa ?? true,
    );
    final errores = _S.validarCamaronera(c);
    if (errores.isNotEmpty) return setState(() => _error = errores.first);
    Navigator.of(context).pop(c);
  }

  @override
  Widget build(BuildContext context) {
    final horas = _S.horasSugeridas(CamaroneraAsistencia(nombre: '', minutosIdaVuelta: _S.leerNumero(_min.text)));
    return AlertDialog(
      title: Text(widget.inicial == null ? 'Nueva camaronera' : 'Editar camaronera'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: _nombre, autofocus: widget.inicial == null, decoration: _deco('Nombre')),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _ubicarEnMapa,
              icon: Icon(
                _latitud != null ? Icons.pin_drop : Icons.map_outlined,
                color: _latitud != null ? _color : null,
              ),
              label: Text(_latitud != null
                  ? '📍 Ubicada: ${_latitud!.toStringAsFixed(4)}, ${_longitud!.toStringAsFixed(4)} (Recalcular)'
                  : 'Ubicar en mapa y calcular ruta'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _km, keyboardType: _teclado, decoration: _deco('Km ida y vuelta', sufijo: 'km')),
            const SizedBox(height: 12),
            TextField(
              controller: _min,
              keyboardType: _teclado,
              onChanged: (_) => setState(() {}),
              decoration: _deco('Minutos ida y vuelta',
                  sufijo: 'min', ayuda: horas == null ? null : 'Horas de viaje sugeridas: ${_numero(horas)} h'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _peajes, keyboardType: _teclado, decoration: _deco('Peajes')),
            if (_error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error, style: const TextStyle(color: Colors.red)),
              ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: _color), onPressed: _aceptar, child: const Text('Aceptar')),
      ],
    );
  }
}

// =============================================================== TARIFAS
class _TabTarifas extends StatefulWidget {
  const _TabTarifas({super.key});

  @override
  State<_TabTarifas> createState() => _TabTarifasState();
}

// Se mantiene vivo al cambiar de pestaña para no perder lo que se está editando.
class _TabTarifasState extends State<_TabTarifas> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final Map<RubroAsistencia, (TextEditingController, TextEditingController)> _ctrl = {
    for (final r in RubroAsistencia.values) r: (TextEditingController(), TextEditingController()),
  };
  bool _sucio = false; // el usuario cambió algo sin guardar
  bool _guardandoPropio = false; // el cambio que llega es el propio guardado
  TarifasAsistencia? _base;

  @override
  void initState() {
    super.initState();
    final s = context.read<SectoresAsistenciaCubit>().state;
    if (s.tarifasCargadas) _cargar(s.tarifas);
  }

  void _cargar(TarifasAsistencia t) {
    _base = t;
    for (final r in RubroAsistencia.values) {
      _ctrl[r]!.$1.text = _numero(t.de(r).costo);
      _ctrl[r]!.$2.text = _numero(t.de(r).pvp);
    }
    _sucio = false;
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.$1.dispose();
      c.$2.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar(TarifasAsistencia actual) async {
    final t = TarifasAsistencia(equipo: actual.equipo, rubros: {
      for (final r in RubroAsistencia.values)
        r: TarifaRubro(
          costo: _S.leerNumero(_ctrl[r]!.$1.text),
          pvp: _S.leerNumero(_ctrl[r]!.$2.text),
          unidad: actual.de(r).unidad,
          descripcion: actual.de(r).descripcion,
        ),
    });
    final u = _usuario(context);
    final cubit = context.read<SectoresAsistenciaCubit>();
    _guardandoPropio = true;
    final ok = await cubit.guardarTarifas(t, usuarioNombre: u.nombre, rol: u.rol);
    _guardandoPropio = false;
    if (ok && mounted) {
      setState(() {
        _sucio = false;
        _base = cubit.state.tarifas;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final puede = _S.puedeAdministrar(_usuario(context).rol);
    return BlocConsumer<SectoresAsistenciaCubit, SectoresAsistenciaState>(
      listenWhen: (a, b) => a.tarifas != b.tarifas || a.tarifasCargadas != b.tarifasCargadas,
      // Llega un cambio (de otro usuario o el propio guardado): se muestra si
      // no hay ediciones pendientes.
      listener: (context, s) {
        if (!s.tarifasCargadas) return;
        if (_guardandoPropio) {
          _base = s.tarifas;
        } else if (!_sucio || _base == null) {
          setState(() => _cargar(s.tarifas));
        } else {
          setState(() {}); // muestra el aviso de cambio de otro usuario
        }
      },
      buildWhen: (a, b) => a.tarifas != b.tarifas || a.tarifasCargadas != b.tarifasCargadas || a.guardando != b.guardando,
      builder: (context, s) {
        if (!s.tarifasCargadas) return const Center(child: CircularProgressIndicator());
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (!s.tarifas.existe)
              Card(
                color: Colors.amber.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('${s.equipo} aún no tiene tarifas. Llénalas y guarda.'),
                ),
              ),
            if (_sucio && _base != s.tarifas)
              Card(
                color: Colors.blue.shade50,
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Otro usuario cambió las tarifas mientras editabas.'),
                  trailing: TextButton(onPressed: () => setState(() => _cargar(s.tarifas)), child: const Text('Ver las nuevas')),
                ),
              ),
            Text('Costo y PVP por unidad de ${s.equipo}', style: const TextStyle(fontWeight: FontWeight.bold, color: _color)),
            const SizedBox(height: 8),
            for (final r in RubroAsistencia.values)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.etiqueta, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('Unidad: ${s.tarifas.de(r).unidad}', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 12, runSpacing: 12, children: [
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: _ctrl[r]!.$1,
                          readOnly: !puede,
                          keyboardType: _teclado,
                          onChanged: (_) => setState(() => _sucio = true),
                          decoration: _deco('Costo', sufijo: r'$'),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: TextField(
                          controller: _ctrl[r]!.$2,
                          readOnly: !puede,
                          keyboardType: _teclado,
                          onChanged: (_) => setState(() => _sucio = true),
                          decoration: _deco('PVP', sufijo: r'$'),
                        ),
                      ),
                    ]),
                  ]),
                ),
              ),
            const SizedBox(height: 12),
            if (puede)
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _color, minimumSize: const Size.fromHeight(48)),
                onPressed: s.guardando ? null : () => _guardar(s.tarifas),
                icon: const Icon(Icons.save_outlined),
                label: const Text('Guardar tarifas'),
              ),
          ],
        );
      },
    );
  }
}
