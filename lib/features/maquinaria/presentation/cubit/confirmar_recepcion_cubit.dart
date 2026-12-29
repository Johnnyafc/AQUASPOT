// lib/features/maquinaria/presentation/cubit/confirmar_recepcion_cubit.dart
//
// Cubit de "Confirmar recepción" (blueprint 1c, sección 2) con su estado en el mismo
// archivo. Recibe los casos de uso por constructor (sin GetIt).
//
// Elecciones de implementación (el plano no las fija):
// - El enum de carga se llama CargaRecepcion para no chocar con Carga de la salida.
// - El caso de uso de confirmar se guarda en _confirmarRecepcion: el nombre "confirmar"
//   queda para el método del cubit.
// - Mientras se confirma un movimiento no se aceptan otras confirmaciones.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/enum/rol_usuario.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/movimiento_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/discrepancia_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/permisos_recepcion_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/confirmar_recepcion_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_recepciones_pendientes_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/reportar_discrepancia_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/archivo_adjunto.dart';

/// Carga de la lista de recepciones pendientes.
enum CargaRecepcion { cargando, lista, error }

class ConfirmarRecepcionState extends Equatable {
  final CargaRecepcion carga;
  final List<MovimientoMaquinaria> pendientes;

  /// Movimiento que se está confirmando ahora (para mostrar el indicador); null si ninguno.
  final String? confirmandoId;

  /// Mensaje del último fallo (vacío si no hay).
  final String mensaje;

  const ConfirmarRecepcionState({
    this.carga = CargaRecepcion.cargando,
    this.pendientes = const [],
    this.confirmandoId,
    this.mensaje = '',
  });

  /// quitarConfirmandoId deja confirmandoId en null.
  ConfirmarRecepcionState copyWith({
    CargaRecepcion? carga,
    List<MovimientoMaquinaria>? pendientes,
    String? confirmandoId,
    String? mensaje,
    bool quitarConfirmandoId = false,
  }) =>
      ConfirmarRecepcionState(
        carga: carga ?? this.carga,
        pendientes: pendientes ?? this.pendientes,
        confirmandoId: quitarConfirmandoId ? null : (confirmandoId ?? this.confirmandoId),
        mensaje: mensaje ?? this.mensaje,
      );

  @override
  List<Object?> get props => [carga, pendientes, confirmandoId, mensaje];
}

class ConfirmarRecepcionCubit extends Cubit<ConfirmarRecepcionState> {
  final ListarRecepcionesPendientesUseCase _listar;
  final ConfirmarRecepcionUseCase _confirmarRecepcion;

  /// Quien confirma: la recepción la firma este usuario.
  final PersonaMovimiento usuario;

  /// Sin este caso de uso no hay botón de discrepancia.
  final ReportarDiscrepanciaUseCase? _reportarDiscrepancia;

  ConfirmarRecepcionCubit({
    required ListarRecepcionesPendientesUseCase listar,
    required ConfirmarRecepcionUseCase confirmar,
    required this.usuario,
    ReportarDiscrepanciaUseCase? reportarDiscrepancia,
  })  : _listar = listar,
        _confirmarRecepcion = confirmar,
        _reportarDiscrepancia = reportarDiscrepancia,
        super(const ConfirmarRecepcionState());

  /// Quien puede confirmar y aún no reportó: ve el botón "No estoy de acuerdo".
  bool puedeReportarDiscrepancia(MovimientoMaquinaria m) =>
      _reportarDiscrepancia != null && puedeConfirmar(m) && DiscrepanciaService.puedeReportar(m);

  /// La recepción espera la decisión del supervisor: el botón de confirmar no se ofrece.
  bool esperaValidacion(MovimientoMaquinaria m) => DiscrepanciaService.bloqueaConfirmacion(m);

  /// Crea una OT por activo y deja la discrepancia pendiente. Devuelve el mensaje de error o null.
  Future<String?> reportarDiscrepancia(
    MovimientoMaquinaria m, {
    required Set<String> itemIds,
    required String observacion,
    required List<ArchivoAdjunto> fotos,
  }) async {
    final caso = _reportarDiscrepancia;
    if (caso == null) return 'No se puede reportar la discrepancia.';
    if (state.confirmandoId != null) return 'Espera a que termine la operación en curso.';
    emit(state.copyWith(confirmandoId: m.id, mensaje: ''));
    final rol = RolUsuario.values.where((r) => r.name == usuario.rol).firstOrNull ??
        RolUsuario.desconocido;
    final resultado = await caso(
      m,
      itemIds: itemIds,
      observacion: observacion,
      fotos: fotos,
      usuario: usuario,
      rol: rol,
    );
    if (isClosed) return null;
    emit(state.copyWith(quitarConfirmandoId: true));
    final error = resultado.fold<String?>((f) => f.message, (_) => null);
    if (error != null) return error;
    await cargar();
    return null;
  }

  /// Trae las recepciones pendientes de [usuario] (lista llena si hay).
  Future<void> cargar() async {
    emit(state.copyWith(carga: CargaRecepcion.cargando, mensaje: ''));
    final resultado = await _listar(usuario.uid, todas: veTodas);
    if (isClosed) return;
    resultado.fold(
      (fallo) => emit(state.copyWith(carga: CargaRecepcion.error, mensaje: fallo.message)),
      (lista) => emit(state.copyWith(carga: CargaRecepcion.lista, pendientes: lista)),
    );
  }

  /// Marca confirmandoId, confirma con [usuario]. Éxito: quita el movimiento de la
  /// lista. Fallo: sigue en la lista y mensaje = el del fallo.
  /// Admin y supervisor ven las recepciones pendientes de todos.
  bool get veTodas => PermisosRecepcionService.veTodas(usuario.rol);

  /// El designado confirma; el admin confirma por él; el supervisor solo ve.
  bool puedeConfirmar(MovimientoMaquinaria m) => PermisosRecepcionService.puedeConfirmar(
        rol: usuario.rol,
        uidUsuario: usuario.uid,
        recibeUid: m.recibe.uid,
      );

  Future<void> confirmar(String movimientoId) async {
    if (state.confirmandoId != null) return;
    final candidatos = state.pendientes.where((m) => m.id == movimientoId);
    final movimiento = candidatos.isEmpty ? null : candidatos.first;
    if (movimiento != null && !puedeConfirmar(movimiento)) {
      emit(state.copyWith(mensaje: 'Solo el designado o un administrador puede confirmar esta recepción.'));
      return;
    }
    final enNombreDe = movimiento != null &&
            PermisosRecepcionService.esEnNombreDeOtro(
              uidUsuario: usuario.uid,
              recibeUid: movimiento.recibe.uid,
            )
        ? movimiento.recibe
        : null;
    emit(state.copyWith(confirmandoId: movimientoId, mensaje: ''));
    final resultado = await _confirmarRecepcion(
      movimientoId: movimientoId,
      por: usuario,
      enNombreDe: enNombreDe,
    );
    if (isClosed) return;
    resultado.fold(
      (fallo) => emit(state.copyWith(quitarConfirmandoId: true, mensaje: fallo.message)),
      (_) => emit(state.copyWith(
        quitarConfirmandoId: true,
        pendientes: state.pendientes.where((m) => m.id != movimientoId).toList(),
      )),
    );
  }
}
