// lib/features/tickets/domain/entities/solicitud_acta_entity.dart

import 'package:equatable/equatable.dart';

/// Pedido del acta de recepción al servidor (campo `solicitudActa` del ticket).
/// La Function genera el PDF una vez por cada [id] nuevo; las versiones de la
/// app que suben su propia acta no escriben este campo.
class SolicitudActaEntity extends Equatable {
  final String id;
  final String fecha; // AAAA-MM-DD que se imprime en el acta
  final List<String> fotosUrls; // fotos de esta recepción, ya en Storage

  const SolicitudActaEntity({required this.id, required this.fecha, this.fotosUrls = const []});

  factory SolicitudActaEntity.nueva({required List<String> fotosUrls, DateTime? ahora}) {
    final momento = ahora ?? DateTime.now();
    return SolicitudActaEntity(
      id: '${momento.millisecondsSinceEpoch}',
      fecha: momento.toString().substring(0, 10),
      fotosUrls: fotosUrls,
    );
  }

  @override
  List<Object?> get props => [id, fecha, fotosUrls];
}
