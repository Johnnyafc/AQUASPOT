// lib/features/maquinaria/domain/entities/activos_viaje.dart
//
// Activos que van en un movimiento: máquina, caracol y/o contador, cada uno
// por su serie. El movimiento necesita al menos uno. Dominio puro.

import 'package:equatable/equatable.dart';

class ActivosViaje extends Equatable {
  final String? serieMaquina;
  final String? serieCaracol;
  final String? serieContador;

  const ActivosViaje({this.serieMaquina, this.serieCaracol, this.serieContador});

  bool get tieneMaquina => _hayTexto(serieMaquina);
  bool get tieneCaracol => _hayTexto(serieCaracol);
  bool get tieneContador => _hayTexto(serieContador);

  /// Hay al menos un activo elegido.
  bool get haySeleccion => tieneMaquina || tieneCaracol || tieneContador;

  ActivosViaje copyWith({
    String? serieMaquina,
    String? serieCaracol,
    String? serieContador,
    bool quitarMaquina = false,
    bool quitarCaracol = false,
    bool quitarContador = false,
  }) =>
      ActivosViaje(
        serieMaquina: quitarMaquina ? null : (serieMaquina ?? this.serieMaquina),
        serieCaracol: quitarCaracol ? null : (serieCaracol ?? this.serieCaracol),
        serieContador: quitarContador ? null : (serieContador ?? this.serieContador),
      );

  @override
  List<Object?> get props => [serieMaquina, serieCaracol, serieContador];
}

bool _hayTexto(String? serie) => serie != null && serie.trim().isNotEmpty;
