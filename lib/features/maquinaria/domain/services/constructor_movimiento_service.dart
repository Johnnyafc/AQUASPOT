// lib/features/maquinaria/domain/services/constructor_movimiento_service.dart
//
// Arma el MovimientoMaquinaria a partir de los datos ya validados del formulario
// y de las URLs de los archivos subidos (copia fija del checklist aplicable).
// Servicio puro Dart: sin Flutter ni Firebase.

import '../entities/accesorio_faltante.dart';
import '../entities/confirmacion_recepcion.dart';
import '../entities/datos_movimiento.dart';
import '../entities/definicion_item.dart';
import '../entities/item_inspeccion.dart';
import '../entities/movimiento_maquinaria.dart';
import '../entities/persona_movimiento.dart';
import '../entities/respuesta_item.dart';
import '../entities/seccion_inspeccion.dart';
import 'capacidades_maquinaria_service.dart';
import 'checklist_maquinaria_service.dart';
import 'resumen_inspeccion_service.dart';

class ConstructorMovimientoService {
  /// `usuario` está reservado: no se guarda en el documento.
  /// `codigo` queda vacío; el repositorio le asigna el código al registrar.
  static MovimientoMaquinaria armar({
    required String id,
    required DatosMovimiento datos,
    required CapacidadesPorSerie capacidades,
    required PersonaMovimiento usuario,
    String? urlFotoHorometro,
    Map<String, List<String>> urlsEvidencias = const {},
    String? urlVideoFinal,
    List<AccesorioFaltante> accesoriosFaltantes = const [],
    required DateTime ahora,
  }) {
    final secciones = ChecklistMaquinariaService.seccionesAplicables(datos.activos, capacidades);
    return MovimientoMaquinaria(
      id: id,
      codigo: '',
      tipo: datos.tipo,
      fecha: datos.fecha!,
      activos: datos.activos,
      horometro: datos.horometro,
      urlFotoHorometro: urlFotoHorometro,
      camaronera: datos.camaronera.trim(),
      reporta: datos.reporta!,
      recibe: datos.recibe!,
      observaciones: datos.observaciones.trim(),
      urlVideoFinal: urlVideoFinal,
      secciones: [
        for (final seccion in secciones)
          SeccionInspeccion(
            seccion: seccion.seccion,
            items: [
              for (final item in seccion.items)
                _itemDe(
                  item,
                  datos.respuestas[item.id],
                  urlsEvidencias[item.id] ?? const <String>[],
                ),
            ],
          ),
      ],
      resumen: ResumenInspeccionService.contar(secciones, datos.respuestas),
      confirmacion: const ConfirmacionRecepcion(),
      creadoEn: ahora,
      accesoriosFaltantes: accesoriosFaltantes,
    );
  }

  /// Copia fija de un ítem: su respuesta (si la hay) y sus evidencias ya subidas.
  static ItemInspeccion _itemDe(
    DefinicionItem item,
    RespuestaItem? respuesta,
    List<String> urls,
  ) =>
      ItemInspeccion(
        itemId: item.id,
        nombre: item.nombre,
        estado: respuesta?.estado,
        cantidad: respuesta?.cantidad,
        comentario: respuesta?.comentario ?? '',
        evidenciasUrls: urls,
      );
}
