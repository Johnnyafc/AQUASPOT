// lib/features/tickets/presentation/pages/evaluacion_mantenimiento_page.dart
//
// 🛠️ EVALUACIÓN TÉCNICA de un MANTENIMIENTO INTERNO (se abre desde la
// Bandeja de Evaluaciones). Actividades del Plan Maestro, del Plan
// Preventivo (con su frecuencia) o NUEVAS, todas
// modificables, con una sola lista de repuestos (del inventario registrado
// o no registrados, "SIN CÓDIGO", con su ficha de creación de código para
// Costos) y "¿Necesita compras?". "Generar y revisar
// informe" arma el PDF y la Solicitud de materiales y abre su revisión. Solo
// dibuja: el estado y el envío están en EvaluacionMantenimientoCubit y las
// reglas en EvaluacionMantenimientoService.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/interruptores_app.dart';
import '../../../../core/utils/limites_foto.dart';
import '../../../../injection_container.dart' as di;
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../catalogo/domain/entities/actividad_catalogo_entity.dart';
import '../../../inventario/domain/entities/item_inventario_entity.dart';
import '../../../plan_preventivo/domain/entities/actividad_preventiva_entity.dart';
import '../../../plan_preventivo/domain/services/plan_preventivo_service.dart';
import '../../domain/entities/actividad_mantenimiento.dart';
import '../../domain/entities/archivo_adjunto.dart';
import '../../domain/entities/ficha_creacion_repuesto_entity.dart';
import '../../domain/entities/repuesto_registrado_entity.dart';
import '../../domain/entities/ticket_entity.dart';
import '../../domain/services/creacion_codigos_mantenimiento_service.dart';
import '../../domain/services/evaluacion_mantenimiento_service.dart';
import '../bloc/evaluacion_mantenimiento_cubit.dart';
import '../services/generador_excel_mantenimiento.dart';
import '../services/generador_pdf_mantenimiento.dart';
import '../../../../core/enum/rol_usuario.dart';
import '../../../../core/enum/ticket_enums.dart';
import '../../domain/entities/origen_inspeccion.dart';
import '../../domain/services/origen_inspeccion_service.dart';
import '../widgets/dialogo_motivo_baja.dart';
import '../widgets/ficha_creacion_repuesto_dialog.dart';
import '../widgets/hallazgos_inspeccion_card.dart';
import '../widgets/resumen_mantenimiento_widget.dart';
import 'revision_evaluacion_mantenimiento_page.dart';

typedef _S = EvaluacionMantenimientoService;

const _azul = Color(0xFF005A9C);

class EvaluacionMantenimientoPage extends StatelessWidget {
  final TicketEntity ticket;

  const EvaluacionMantenimientoPage({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<EvaluacionMantenimientoCubit>()..cargar(ticket),
      child: BlocListener<EvaluacionMantenimientoCubit, EvaluacionMantenimientoState>(
        listenWhen: _cambioDeBaja,
        listener: _avisarBaja,
        child: const _VistaEvaluacionMantenimiento(),
      ),
    );
  }
}

/// Avisa solo cuando cambia el resultado de una baja o cuando se anula.
bool _cambioDeBaja(EvaluacionMantenimientoState antes, EvaluacionMantenimientoState ahora) =>
    (ahora.mensajeBaja.isNotEmpty && ahora.mensajeBaja != antes.mensajeBaja) ||
    (ahora.anulado && !antes.anulado);

/// Muestra el resultado de la baja (con la sugerencia si ya no quedan componentes)
/// y, si se anuló el requerimiento, avisa y cierra la Evaluación Técnica.
void _avisarBaja(BuildContext context, EvaluacionMantenimientoState s) {
  final mensajero = ScaffoldMessenger.of(context);
  if (s.anulado) {
    mensajero.showSnackBar(const SnackBar(content: Text('Requerimiento anulado.')));
    Navigator.of(context).pop(true);
    return;
  }
  final origen = s.ticket?.mantenimientoInterno?.origenInspeccion;
  final bajaOk = s.mensajeBaja == EvaluacionMantenimientoCubit.mensajeBajaOk;
  final sugerir = bajaOk && origen != null && OrigenInspeccionService.todosDadosDeBaja(origen);
  mensajero.showSnackBar(SnackBar(
    backgroundColor: bajaOk ? null : Colors.red,
    content: Text(sugerir
        ? '${s.mensajeBaja}. Ya no quedan componentes: considera anular el requerimiento.'
        : s.mensajeBaja),
  ));
}

class _VistaEvaluacionMantenimiento extends StatefulWidget {
  const _VistaEvaluacionMantenimiento();

  @override
  State<_VistaEvaluacionMantenimiento> createState() => _VistaEvaluacionMantenimientoState();
}

class _VistaEvaluacionMantenimientoState extends State<_VistaEvaluacionMantenimiento> {
  bool _generando = false;

  String _nombreUsuario() {
    final auth = context.read<AuthBloc>().state;
    return auth is Authenticated ? auth.usuario.nombre : 'SISTEMA';
  }

  /// Rol de la sesión (null si no hay sesión).
  RolUsuario? _rolSesion() {
    final auth = context.read<AuthBloc>().state;
    return auth is Authenticated ? auth.usuario.rol : null;
  }

  /// Supervisor o admin, con una OT de inspección todavía sin confirmar.
  bool _puedeGestionarBaja(TicketEntity ticket) {
    final rol = _rolSesion();
    final esSupervisor = rol == RolUsuario.supervisor || rol == RolUsuario.admin;
    return esSupervisor &&
        ticket.mantenimientoInterno?.origenInspeccion != null &&
        ticket.estadoActual == EstadoTicket.recepcionFisica;
  }

  /// Pide el motivo y da de baja el componente elegido.
  Future<void> _pedirBaja(ComponenteInspeccion componente) async {
    final motivo = await mostrarDialogoMotivoBaja(
      context,
      titulo: 'Dar de baja: ${componente.nombre}',
      anular: false,
    );
    if (motivo == null || !mounted) return;
    final rol = _rolSesion();
    if (rol == null) return;
    await context.read<EvaluacionMantenimientoCubit>().darDeBaja(
          itemId: componente.itemId,
          movimientoId: componente.movimientoId,
          motivo: motivo.motivo,
          nota: motivo.nota,
          usuarioNombre: _nombreUsuario(),
          rol: rol,
        );
  }

  /// Pide el motivo y anula el requerimiento de la inspección.
  Future<void> _pedirAnulacion() async {
    final motivo = await mostrarDialogoMotivoBaja(
      context,
      titulo: 'Anular requerimiento',
      anular: true,
    );
    if (motivo == null || !mounted) return;
    final rol = _rolSesion();
    if (rol == null) return;
    await context.read<EvaluacionMantenimientoCubit>().anularRequerimiento(
          motivo: motivo.motivo,
          nota: motivo.nota,
          usuarioNombre: _nombreUsuario(),
          rol: rol,
        );
  }

  /// Arma el informe PDF y la Solicitud de materiales y abre su revisión;
  /// si allí se confirma y se guarda, cierra la evaluación.
  Future<void> _generarYRevisar() async {
    final cubit = context.read<EvaluacionMantenimientoCubit>();
    if (!cubit.validarParaInforme()) return;
    final s = cubit.state;
    setState(() => _generando = true);
    try {
      final pdf = InterruptoresApp.informeEnServidor
          ? null // lo arma el servidor al confirmar
          : await GeneradorPdfMantenimiento.generar(
              ticket: s.ticket!,
              actividades: s.actividades,
              nombreTecnico: _nombreUsuario(),
            );
      final excel = GeneradorExcelMantenimiento.generar(ticket: s.ticket!, actividades: s.actividades);
      if (!mounted) return;
      setState(() => _generando = false);
      final guardada = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: RevisionEvaluacionMantenimientoPage(pdfBytes: pdf, excelBytes: excel),
        ),
      ));
      if (guardada == true && mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _generando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al generar el informe: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EvaluacionMantenimientoCubit, EvaluacionMantenimientoState>(
      // Borrador recuperado: aviso con opción de empezar de cero.
      listenWhen: (a, b) => a.versionFormulario != b.versionFormulario && b.borradorRecuperado,
      listener: (context, s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Se recuperó lo avanzado en esta evaluación.'),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: 'DESCARTAR',
          onPressed: context.read<EvaluacionMantenimientoCubit>().descartarBorrador,
        ),
      )),
      builder: (context, s) {
        final ticket = s.ticket;
        final enviando = s.envio == EnvioEvaluacionMantenimiento.enviando || _generando;
        final puedeBaja = ticket != null && _puedeGestionarBaja(ticket);
        final origen = ticket?.mantenimientoInterno?.origenInspeccion;
        return Scaffold(
          appBar: AppBar(
            title: Text('Evaluación Técnica — Mantenimiento: ${ticket?.id ?? ''}'),
            actions: [
              if (puedeBaja)
                IconButton(
                  tooltip: 'Anular requerimiento',
                  icon: const Icon(Icons.block),
                  onPressed: enviando ? null : _pedirAnulacion,
                ),
            ],
            backgroundColor: _azul,
            foregroundColor: Colors.white,
          ),
          body: ticket == null || s.carga == CargaEvaluacionMantenimiento.cargando
              ? const Center(child: CircularProgressIndicator())
              : AbsorbPointer(
                  absorbing: enviando,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 850),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (s.carga == CargaEvaluacionMantenimiento.error)
                              _Aviso(texto: 'No se pudo cargar todo:\n${s.mensaje}', color: Colors.red),
                            _FichaMantenimiento(ticket: ticket),
                            const SizedBox(height: 20),
                            if (origen != null) ...[
                              HallazgosInspeccionCard(
                                origen,
                                puedeDarDeBaja: puedeBaja,
                                onDarDeBaja: _pedirBaja,
                              ),
                              const SizedBox(height: 20),
                            ],
                            _SeccionActividades(estado: s),
                            const SizedBox(height: 20),
                            _TarjetaCompras(estado: s),
                            if (s.errores.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              _Aviso(texto: s.errores.map((e) => '• $e').join('\n'), color: Colors.red),
                            ],
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: _azul, foregroundColor: Colors.white),
                                icon: _generando
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.description_outlined),
                                label: Text(_generando ? 'GENERANDO INFORME Y EXCEL...' : 'GENERAR Y REVISAR INFORME'),
                                onPressed: _generarYRevisar,
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

// ============================================================ Ficha
/// Datos con los que se creó el requerimiento, con sus fotos (regla del
/// CLAUDE.md para mantenimiento interno).
class _FichaMantenimiento extends StatelessWidget {
  final TicketEntity ticket;

  const _FichaMantenimiento({required this.ticket});

  @override
  Widget build(BuildContext context) => ResumenMantenimientoWidget(ticket: ticket, titulo: 'Datos del requerimiento');
}

// ============================================================ Actividades
class _SeccionActividades extends StatelessWidget {
  final EvaluacionMantenimientoState estado;

  const _SeccionActividades({required this.estado});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EvaluacionMantenimientoCubit>();
    final sinPlan = _S.equipoCatalogo(estado.ticket!) == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('ACTIVIDADES A REALIZAR', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _azul)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Plan Maestro'),
            onPressed: sinPlan
                ? null
                : () async {
                    final elegida = await _elegirActividad(context, _S.disponibles(estado.catalogo, estado.actividades));
                    if (elegida != null) cubit.agregarActividad(elegida);
                  },
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_repeat),
            label: const Text('Plan preventivo'),
            onPressed: () async {
              final elegida =
                  await _elegirPreventiva(context, _S.preventivasDisponibles(estado.planPreventivo, estado.actividades));
              if (elegida != null) cubit.agregarActividadPreventiva(elegida);
            },
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Actividad nueva'),
            onPressed: () async {
              final nueva = await _pedirActividadNueva(context);
              if (nueva != null) cubit.agregarActividadNueva(nueva.nombre, nueva.horas);
            },
          ),
        ]),
        if (sinPlan)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Este equipo aún no tiene Plan Maestro: use "Actividad nueva".',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ),
        if (estado.actividades.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Agregue las actividades que se realizarán.', style: TextStyle(color: Colors.grey)),
          ),
        for (var i = 0; i < estado.actividades.length; i++)
          _TarjetaActividad(
            key: ValueKey('act_${estado.actividades[i].codigo}_${estado.versionFormulario}'),
            indice: i,
            actividad: estado.actividades[i],
            inventario: estado.inventario,
            fichas: estado.fichas,
          ),
      ],
    );
  }

  Future<({String nombre, double? horas})?> _pedirActividadNueva(BuildContext context) {
    final nombreCtrl = TextEditingController();
    final horasCtrl = TextEditingController();
    String? error;
    return showDialog<({String nombre, double? horas})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Actividad nueva'),
          content: SizedBox(
            width: 460,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: nombreCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: 'Nombre de la actividad', errorText: error),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: horasCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                decoration: const InputDecoration(labelText: 'Horas hombre (opcional)', suffixText: 'HH'),
              ),
              const SizedBox(height: 8),
              const Text('Queda solo en este ticket, con la misma estructura: observación, fotos y repuestos.',
                  style: TextStyle(fontSize: 12, color: Colors.grey)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                final e = _S.validarActividadNueva(nombreCtrl.text);
                if (e != null) return setState(() => error = e);
                Navigator.of(context).pop((
                  nombre: nombreCtrl.text,
                  horas: double.tryParse(horasCtrl.text.trim().replaceAll(',', '.')),
                ));
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
  }

  /// Actividades del Plan Preventivo de la máquina, con su frecuencia.
  Future<ActividadPreventivaEntity?> _elegirPreventiva(BuildContext context, List<ActividadPreventivaEntity> lista) {
    var texto = '';
    return showDialog<ActividadPreventivaEntity>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final filtradas = PlanPreventivoService.buscar(lista, texto);
          return AlertDialog(
            title: const Text('Agregar actividad del Plan Preventivo'),
            content: SizedBox(
              width: 560,
              height: 460,
              child: Column(children: [
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar por código o nombre'),
                  onChanged: (v) => setState(() => texto = v),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtradas.isEmpty
                      ? const Center(
                          child: Text('Sin actividades preventivas disponibles para esta máquina.\n'
                              'Se agregan desde el menú → Plan Preventivo.',
                              textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          itemCount: filtradas.length,
                          itemBuilder: (context, i) {
                            final a = filtradas[i];
                            final hh = a.horasHombre % 1 == 0 ? a.horasHombre.toInt() : a.horasHombre;
                            return ListTile(
                              dense: true,
                              leading: const Icon(Icons.event_repeat, color: Color(0xFF2E7D32)),
                              title: Text('${a.codigo} — ${a.nombre}'),
                              subtitle: Text('${PlanPreventivoService.textoFrecuencia(a)} · $hh HH · '
                                  '${a.repuestos.length} repuesto(s)'),
                              onTap: () => Navigator.of(context).pop(a),
                            );
                          },
                        ),
                ),
              ]),
            ),
            actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar'))],
          );
        },
      ),
    );
  }

  Future<ActividadCatalogoEntity?> _elegirActividad(BuildContext context, List<ActividadCatalogoEntity> lista) {
    var texto = '';
    return showDialog<ActividadCatalogoEntity>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final filtradas = _S.buscarActividades(lista, texto);
          return AlertDialog(
            title: const Text('Agregar actividad del Plan Maestro'),
            content: SizedBox(
              width: 560,
              height: 460,
              child: Column(children: [
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar por código o nombre'),
                  onChanged: (v) => setState(() => texto = v),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtradas.isEmpty
                      ? const Center(child: Text('Sin actividades disponibles.', style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          itemCount: filtradas.length,
                          itemBuilder: (context, i) {
                            final a = filtradas[i];
                            final repuestos = _S.desdeCatalogo(a).repuestos.length;
                            return ListTile(
                              dense: true,
                              title: Text('${a.codigo} — ${a.nombre}'),
                              subtitle: Text('${a.horasHombre == null ? 'HH variable' : '${a.horasHombre! % 1 == 0 ? a.horasHombre!.toInt() : a.horasHombre} HH'} · '
                                  '$repuestos repuesto(s)'),
                              onTap: () => Navigator.of(context).pop(a),
                            );
                          },
                        ),
                ),
              ]),
            ),
            actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar'))],
          );
        },
      ),
    );
  }
}

class _TarjetaActividad extends StatelessWidget {
  final int indice;
  final ActividadMantenimiento actividad;
  final List<ItemInventarioEntity> inventario;
  final Map<String, FichaCreacionRepuestoEntity> fichas;

  const _TarjetaActividad({
    super.key,
    required this.indice,
    required this.actividad,
    required this.inventario,
    required this.fichas,
  });

  String _numero(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

  Future<void> _agregarFotos(BuildContext context, {required bool camara}) async {
    final cubit = context.read<EvaluacionMantenimientoCubit>();
    try {
      final picker = ImagePicker();
      final elegidas = camara
          ? [?await picker.pickImage(source: ImageSource.camera, maxWidth: ladoMaximoFoto, maxHeight: ladoMaximoFoto, imageQuality: 70)]
          : await picker.pickMultiImage(maxWidth: ladoMaximoFoto, maxHeight: ladoMaximoFoto, imageQuality: 70);
      final adjuntos = [
        for (final f in elegidas)
          ArchivoAdjunto(
            bytes: await f.readAsBytes(),
            nombre: f.name.isNotEmpty ? f.name : 'foto_${DateTime.now().millisecondsSinceEpoch}.jpg',
            tipoContenido: f.mimeType,
          ),
      ];
      if (adjuntos.isNotEmpty) cubit.agregarFotos(indice, adjuntos);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('🛑 Error al adjuntar fotos: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _editarCantidad(BuildContext context, int j) async {
    final cubit = context.read<EvaluacionMantenimientoCubit>();
    final r = actividad.repuestos[j];
    final ctrl = TextEditingController(text: _numero(r.cantidad));
    final valor = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(r.descripcion, style: const TextStyle(fontSize: 15)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: InputDecoration(labelText: 'Cantidad', suffixText: r.unidad),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(double.tryParse(ctrl.text.trim().replaceAll(',', '.'))),
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
    if (valor != null) cubit.cambiarCantidad(indice, j, valor);
  }

  /// Ficha de creación de código del repuesto sin código [j] (la misma para
  /// ese repuesto en todas las actividades).
  Future<void> _editarFicha(BuildContext context, int j) async {
    final cubit = context.read<EvaluacionMantenimientoCubit>();
    final r = actividad.repuestos[j];
    final ficha = await FichaCreacionRepuestoDialog.mostrar(
      context,
      inicial: fichas[CreacionCodigosMantenimientoService.claveFicha(r.descripcion)] ??
          CreacionCodigosMantenimientoService.fichaInicial(r),
      titulo: r.descripcion,
    );
    if (ficha != null) cubit.ponerFicha(r.descripcion, ficha);
  }

  /// Repuesto que no está en el inventario: descripción, unidad y cantidad;
  /// enseguida se pide su ficha de creación de código.
  Future<void> _pedirRepuestoNoRegistrado(BuildContext context) async {
    final cubit = context.read<EvaluacionMantenimientoCubit>();
    final descCtrl = TextEditingController();
    final cantCtrl = TextEditingController(text: '1');
    var unidad = _S.unidades.first;
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Repuesto no registrado'),
          content: SizedBox(
            width: 460,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: descCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Descripción'),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: unidad,
                    decoration: const InputDecoration(labelText: 'Unidad'),
                    items: [for (final u in _S.unidades) DropdownMenuItem(value: u, child: Text(u))],
                    onChanged: (v) => unidad = v ?? unidad,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: TextField(
                    controller: cantCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                    decoration: const InputDecoration(labelText: 'Cantidad'),
                  ),
                ),
              ]),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
              const SizedBox(height: 8),
              Text('Se marcará "SIN CÓDIGO": llene su ficha de creación de código para que Costos lo cree.',
                  style: TextStyle(fontSize: 12, color: Colors.orange.shade900)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                final e = _S.validarRepuestoNoRegistrado(descCtrl.text, _cantidad(cantCtrl.text));
                if (e != null) return setState(() => error = e);
                Navigator.of(context).pop(true);
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    cubit.agregarRepuestoNoRegistrado(indice, descripcion: descCtrl.text, unidad: unidad, cantidad: _cantidad(cantCtrl.text)!);
    final desc = descCtrl.text.trim().toUpperCase();
    if (!context.mounted || fichas.containsKey(CreacionCodigosMantenimientoService.claveFicha(desc))) return;
    final ficha = await FichaCreacionRepuestoDialog.mostrar(
      context,
      inicial: CreacionCodigosMantenimientoService.fichaInicial(
          RepuestoRegistradoEntity(codigo: '', descripcion: desc, unidad: unidad)),
      titulo: desc,
    );
    if (ficha != null) cubit.ponerFicha(desc, ficha);
  }

  double? _cantidad(String texto) => double.tryParse(texto.trim().replaceAll(',', '.'));

  Future<ItemInventarioEntity?> _elegirRepuesto(BuildContext context) {
    var texto = '';
    return showDialog<ItemInventarioEntity>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final resultados = _S.buscarInventario(inventario, texto);
          return AlertDialog(
            title: const Text('Agregar repuesto del inventario'),
            content: SizedBox(
              width: 560,
              height: 460,
              child: Column(children: [
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Código o descripción'),
                  onChanged: (v) => setState(() => texto = v),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: texto.trim().isEmpty
                      ? const Center(child: Text('Escriba para buscar en lo registrado en bodega.', style: TextStyle(color: Colors.grey)))
                      : resultados.isEmpty
                          ? const Center(child: Text('Sin resultados.', style: TextStyle(color: Colors.grey)))
                          : ListView.builder(
                              itemCount: resultados.length,
                              itemBuilder: (context, i) {
                                final it = resultados[i];
                                return ListTile(
                                  dense: true,
                                  title: Text(it.descripcion),
                                  subtitle: Text('${it.codigo} · ${it.unidad} · Stock: ${_numero(it.stockNetoDisponible)}'),
                                  onTap: () => Navigator.of(context).pop(it),
                                );
                              },
                            ),
                ),
              ]),
            ),
            actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar'))],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EvaluacionMantenimientoCubit>();
    final a = actividad;
    // En el celular los campos van uno debajo de otro.
    final angosto = MediaQuery.sizeOf(context).width < 600;
    final nombre = TextFormField(
      initialValue: a.nombre,
      minLines: 1,
      maxLines: 3,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(fontWeight: FontWeight.bold),
      decoration: const InputDecoration(labelText: 'Nombre de la actividad', isDense: true),
      onChanged: (v) => cubit.cambiarNombre(indice, v),
    );
    final horas = TextFormField(
      initialValue: a.horasHombre > 0 ? _numero(a.horasHombre) : '',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: const InputDecoration(labelText: 'Horas hombre', border: OutlineInputBorder(), isDense: true),
      onChanged: (v) => cubit.cambiarHoras(indice, double.tryParse(v.trim().replaceAll(',', '.'))),
    );
    final observacion = TextFormField(
      initialValue: a.observacion,
      maxLines: 2,
      decoration: const InputDecoration(labelText: 'Observación', border: OutlineInputBorder(), isDense: true),
      onChanged: (v) => cubit.cambiarObservacion(indice, v),
    );
    return Card(
      margin: const EdgeInsets.only(top: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: Colors.grey.shade300)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Text('${indice + 1}. ${a.codigo}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
              // El nombre se puede editar (el código no cambia).
              if (angosto) const Spacer() else Expanded(child: nombre),
              IconButton(
                tooltip: 'Quitar actividad',
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => cubit.quitarActividad(indice),
              ),
            ]),
            if (angosto) nombre,
            const SizedBox(height: 8),
            if (angosto) ...[
              horas,
              const SizedBox(height: 8),
              observacion,
            ] else
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 130, child: horas),
                const SizedBox(width: 12),
                Expanded(child: observacion),
              ]),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Tomar foto'),
                onPressed: () => _agregarFotos(context, camara: true),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Desde archivos'),
                onPressed: () => _agregarFotos(context, camara: false),
              ),
              for (var j = 0; j < a.fotos.length; j++)
                Stack(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.memory(a.fotos[j].bytes, width: 56, height: 56, fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(width: 56, height: 56, color: Colors.grey.shade200)),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: InkWell(
                      onTap: () => cubit.quitarFoto(indice, j),
                      child: const CircleAvatar(radius: 9, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)),
                    ),
                  ),
                ]),
            ]),
            const Divider(height: 24),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text('Repuestos (${a.repuestos.length})', style: const TextStyle(fontWeight: FontWeight.bold, color: _azul)),
              ),
              TextButton.icon(
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text('Agregar repuesto'),
                onPressed: () async {
                  final item = await _elegirRepuesto(context);
                  if (item != null) cubit.agregarRepuesto(indice, item);
                },
              ),
              TextButton.icon(
                icon: Icon(Icons.post_add, size: 18, color: Colors.orange.shade900),
                label: Text('No registrado', style: TextStyle(color: Colors.orange.shade900)),
                onPressed: () => _pedirRepuestoNoRegistrado(context),
              ),
            ]),
            if (a.repuestos.isEmpty)
              const Text('Sin repuestos.', style: TextStyle(fontSize: 12, color: Colors.grey)),
            for (var j = 0; j < a.repuestos.length; j++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                // En el celular la descripción va arriba y los controles debajo.
                child: Flex(
                    direction: angosto ? Axis.vertical : Axis.horizontal,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: angosto ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        flex: angosto ? 0 : 1,
                        fit: FlexFit.tight,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(a.repuestos[j].descripcion, style: const TextStyle(fontSize: 13)),
                          if (_S.esSinCodigo(a.repuestos[j])) ...[
                            Text('SIN CÓDIGO · ${a.repuestos[j].unidad}',
                                style: TextStyle(fontSize: 11, color: Colors.orange.shade900, fontWeight: FontWeight.bold)),
                            _BotonFicha(
                              ficha: fichas[CreacionCodigosMantenimientoService.claveFicha(a.repuestos[j].descripcion)],
                              onPressed: () => _editarFicha(context, j),
                            ),
                          ] else
                            Text('${a.repuestos[j].codigo} · ${a.repuestos[j].unidad}',
                                style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ]),
                      ),
                      Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.end, children: [
                        IconButton(
                          tooltip: 'Restar 1',
                          icon: const Icon(Icons.remove_circle_outline, size: 20),
                          onPressed: a.repuestos[j].cantidad > 1
                              ? () => cubit.cambiarCantidad(indice, j, a.repuestos[j].cantidad - 1)
                              : null,
                        ),
                        InkWell(
                          onTap: () => _editarCantidad(context, j),
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 48),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(4)),
                            child: Text(_numero(a.repuestos[j].cantidad), textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.bold, color: a.repuestos[j].cantidad > 0 ? null : Colors.red)),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Sumar 1',
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                          onPressed: () => cubit.cambiarCantidad(indice, j, a.repuestos[j].cantidad + 1),
                        ),
                        IconButton(
                          tooltip: 'Quitar repuesto',
                          icon: const Icon(Icons.close, size: 20, color: Colors.red),
                          onPressed: () => cubit.quitarRepuesto(indice, j),
                        ),
                      ]),
                    ]),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Llenar ficha" (naranja) o "Ficha lista" (verde) de un repuesto sin código.
class _BotonFicha extends StatelessWidget {
  final FichaCreacionRepuestoEntity? ficha;
  final VoidCallback onPressed;

  const _BotonFicha({required this.ficha, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final lista = ficha?.completa ?? false;
    final color = lista ? Colors.green.shade700 : Colors.orange.shade900;
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          minimumSize: const Size(0, 28),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: color,
        ),
        icon: Icon(lista ? Icons.check_circle : Icons.assignment_late_outlined, size: 16),
        label: Text(lista ? 'Ficha de creación lista (editar)' : 'Llenar ficha de creación de código',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        onPressed: onPressed,
      ),
    );
  }
}

// ============================================================ Compras
class _TarjetaCompras extends StatelessWidget {
  final EvaluacionMantenimientoState estado;

  const _TarjetaCompras({required this.estado});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EvaluacionMantenimientoCubit>();
    final necesita = estado.necesitaCompras;
    return Card(
      color: necesita ? Colors.white : const Color(0xFFFFF3E0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: necesita ? Colors.grey.shade300 : Colors.orange.shade800, width: necesita ? 1 : 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(children: [
          CheckboxListTile(
            value: necesita,
            contentPadding: EdgeInsets.zero,
            activeColor: _azul,
            title: const Text('¿Necesita compras?', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(necesita
                ? 'Sí, este mantenimiento necesita compras de repuestos o insumos.'
                : 'NO necesita compras (se alertará al flujo en naranja).'),
            onChanged: (v) => cubit.cambiarNecesitaCompras(v ?? true),
          ),
          if (!necesita)
            TextFormField(
              key: ValueKey('motivo_no_compras_${estado.versionFormulario}'),
              initialValue: estado.motivoNoCompras,
              decoration: const InputDecoration(
                labelText: 'Motivo por el cual NO requiere compras (opcional)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: cubit.cambiarMotivoNoCompras,
            ),
        ]),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  final String texto;
  final MaterialColor color;

  const _Aviso({required this.texto, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade200),
      ),
      child: Text(texto, style: TextStyle(color: color.shade800)),
    );
  }
}
