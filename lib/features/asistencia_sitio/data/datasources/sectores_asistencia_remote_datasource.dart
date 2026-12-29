// lib/features/asistencia_sitio/data/datasources/sectores_asistencia_remote_datasource.dart
//
// Firestore de "Sectores y viáticos": `sectores_asistencia` (un documento por
// sector) y `tarifas_asistencia/{equipo}`. Lecturas en tiempo real
// (snapshots), filtradas por equipo.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aquaspot_postventa/core/services/lectura_servidor.dart';
import '../../domain/entities/sector_asistencia_entity.dart';
import '../../domain/entities/tarifas_asistencia_entity.dart';
import '../../domain/services/sectores_asistencia_service.dart';
import '../models/asistencia_sitio_models.dart';

abstract class SectoresAsistenciaRemoteDataSource {
  Stream<List<SectorAsistencia>> escucharSectores(String equipo);
  Stream<TarifasAsistencia> escucharTarifas(String equipo);
  Future<SectorAsistencia> guardarSector(SectorAsistencia sector, {required String usuarioNombre});
  Future<void> cambiarActivo(String id, bool activo, {required String usuarioNombre});
  Future<void> guardarTarifas(TarifasAsistencia tarifas, {required String usuarioNombre});
}

class SectoresAsistenciaRemoteDataSourceImpl implements SectoresAsistenciaRemoteDataSource {
  static const coleccionSectores = 'sectores_asistencia';
  static const coleccionTarifas = 'tarifas_asistencia';
  final FirebaseFirestore firestore;

  SectoresAsistenciaRemoteDataSourceImpl({required this.firestore});

  @override
  Stream<List<SectorAsistencia>> escucharSectores(String equipo) => firestore
      .collection(coleccionSectores)
      .where('equipo', isEqualTo: equipo)
      .snapshotsDeServidor()
      .map((q) => [for (final d in q.docs) SectorAsistenciaModel.fromJson(d.data(), d.id)]);

  @override
  Stream<TarifasAsistencia> escucharTarifas(String equipo) => firestore
      .collection(coleccionTarifas)
      .doc(equipo)
      .snapshotsDeServidor()
      .map((d) => d.exists && d.data() != null
          ? TarifasAsistenciaModel.fromJson(d.data()!, equipo)
          : TarifasAsistencia.vacia(equipo));

  /// Nuevo: se crea en una transacción que falla si el id ya existe (otro
  /// usuario lo creó a la vez). Edición: merge solo de los campos editables.
  @override
  Future<SectorAsistencia> guardarSector(SectorAsistencia sector, {required String usuarioNombre}) async {
    final auditoria = {'actualizadoPor': usuarioNombre, 'actualizadoEn': FieldValue.serverTimestamp()};
    if (!sector.esNuevo) {
      await firestore
          .collection(coleccionSectores)
          .doc(sector.id)
          .set({...SectorAsistenciaModel.toJson(sector), ...auditoria}, SetOptions(merge: true));
      return sector;
    }
    final ref = firestore
        .collection(coleccionSectores)
        .doc(SectoresAsistenciaService.idPara(sector.equipo, sector.nombre));
    await firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (snap.exists) {
        throw Exception('Ya existe un sector "${sector.nombre}" en ${sector.equipo} (quizá otro usuario lo acaba de crear).');
      }
      tx.set(ref, {
        ...SectorAsistenciaModel.toJson(sector),
        'activo': true,
        'creadoPor': usuarioNombre,
        'creadoEn': FieldValue.serverTimestamp(),
        ...auditoria,
      });
    });
    return sector.copyWith(id: ref.id, activo: true);
  }

  @override
  Future<void> cambiarActivo(String id, bool activo, {required String usuarioNombre}) {
    return firestore.collection(coleccionSectores).doc(id).update({
      'activo': activo,
      'actualizadoPor': usuarioNombre,
      'actualizadoEn': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> guardarTarifas(TarifasAsistencia tarifas, {required String usuarioNombre}) {
    return firestore.collection(coleccionTarifas).doc(tarifas.equipo).set({
      ...TarifasAsistenciaModel.toJson(tarifas),
      'actualizadoPor': usuarioNombre,
      'actualizadoEn': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
