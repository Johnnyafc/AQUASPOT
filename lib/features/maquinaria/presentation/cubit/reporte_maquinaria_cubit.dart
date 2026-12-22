// lib/features/maquinaria/presentation/cubit/reporte_maquinaria_cubit.dart
//
// Reporte de maquinaria (blueprint 4b, sección 4). El cubit toma un rango de
// fechas, pide los movimientos, arma las tablas y deja el Excel listo para
// compartir; la página lo comparte y luego llama a consumirArchivo().
// Sin Flutter UI ni Firebase.

import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:aquaspot_postventa/core/errors/failures.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/tabla_reporte.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/services/reporte_maquinaria_service.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/usecases/listar_movimientos_entre_usecase.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/services/generador_excel_maquinaria.dart';

/// Excel generado: nombre del archivo y sus bytes.
class ArchivoReporte extends Equatable {
  final String nombre;
  final Uint8List bytes;

  const ArchivoReporte({required this.nombre, required this.bytes});

  @override
  List<Object?> get props => [nombre, bytes];
}

class ReporteMaquinariaState extends Equatable {
  final DateTime desde;
  final DateTime hasta;
  final bool generando;

  /// Error o aviso para el usuario; vacío = nada que mostrar.
  final String mensaje;

  /// Excel listo para compartir; null si no hay uno pendiente.
  final ArchivoReporte? archivo;

  const ReporteMaquinariaState({
    required this.desde,
    required this.hasta,
    this.generando = false,
    this.mensaje = '',
    this.archivo,
  });

  /// quitarArchivo deja en null el archivo (copyWith no puede ponerlo en null).
  ReporteMaquinariaState copyWith({
    DateTime? desde,
    DateTime? hasta,
    bool? generando,
    String? mensaje,
    ArchivoReporte? archivo,
    bool quitarArchivo = false,
  }) =>
      ReporteMaquinariaState(
        desde: desde ?? this.desde,
        hasta: hasta ?? this.hasta,
        generando: generando ?? this.generando,
        mensaje: mensaje ?? this.mensaje,
        archivo: quitarArchivo ? null : (archivo ?? this.archivo),
      );

  @override
  List<Object?> get props => [desde, hasta, generando, mensaje, archivo];
}

class ReporteMaquinariaCubit extends Cubit<ReporteMaquinariaState> {
  final ListarMovimientosEntreUseCase listarMovimientos;
  final DateTime Function() ahora;
  final Uint8List Function(TablaReporte resumen, TablaReporte detalle) _generarExcel;

  ReporteMaquinariaCubit({
    required this.listarMovimientos,
    required this.ahora,
    Uint8List Function(TablaReporte resumen, TablaReporte detalle)? generarExcel,
  })  : _generarExcel = generarExcel ?? GeneradorExcelMaquinaria.generar,
        super(_estadoInicial(ahora));

  /// Rango por defecto: desde el día 1 del mes de ahora() hasta el día de ahora().
  static ReporteMaquinariaState _estadoInicial(DateTime Function() ahora) {
    final hoy = ahora();
    return ReporteMaquinariaState(
      desde: DateTime(hoy.year, hoy.month, 1),
      hasta: DateTime(hoy.year, hoy.month, hoy.day),
    );
  }

  void cambiarDesde(DateTime fecha) {
    emit(state.copyWith(desde: fecha));
  }

  void cambiarHasta(DateTime fecha) {
    emit(state.copyWith(hasta: fecha));
  }

  /// Pide los movimientos del rango y deja el archivo o el mensaje (ver blueprint 4b, sección 4).
  Future<void> generar() async {
    if (state.generando) return;
    final desde = state.desde;
    final hasta = state.hasta;
    emit(state.copyWith(generando: true, mensaje: ''));
    try {
      final resultado = await listarMovimientos(desde, hasta);
      if (isClosed) return;

      final movimientos = _valor(resultado);
      if (movimientos == null) {
        final error = _falla(resultado) ?? 'No se pudo leer los movimientos.';
        emit(state.copyWith(generando: false, mensaje: error));
        return;
      }
      final delRango = ReporteMaquinariaService.filtrarPorRango(movimientos, desde, hasta);
      if (delRango.isEmpty) {
        emit(state.copyWith(generando: false, mensaje: 'No hay movimientos en ese rango.'));
        return;
      }
      final bytes = _generarExcel(
        ReporteMaquinariaService.resumen(delRango),
        ReporteMaquinariaService.detalle(delRango),
      );
      emit(state.copyWith(
        generando: false,
        mensaje: '',
        archivo: ArchivoReporte(
          nombre: ReporteMaquinariaService.nombreArchivo(desde, hasta),
          bytes: bytes,
        ),
      ));
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(generando: false, mensaje: 'No se pudo generar el Excel: $error'));
    }
  }

  /// Deja archivo en null (la página ya lo compartió).
  void consumirArchivo() {
    emit(state.copyWith(quitarArchivo: true));
  }
}

/// Valor del resultado, o null si falló.
T? _valor<T>(Either<Failure, T> resultado) => resultado.fold<T?>((_) => null, (valor) => valor);

/// Mensaje del fallo, o null si el resultado es correcto.
String? _falla<T>(Either<Failure, T> resultado) =>
    resultado.fold<String?>((fallo) => fallo.message, (_) => null);
