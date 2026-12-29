// lib/features/reportes/data/datasources/facturacion_remote_datasource_impl.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/facturacion_ticket_model.dart';
import 'facturacion_remote_datasource.dart';

class FacturacionRemoteDataSourceImpl implements FacturacionRemoteDataSource {
  final FirebaseFirestore firestore;

  FacturacionRemoteDataSourceImpl({required this.firestore});

  @override
  Future<List<FacturacionTicketModel>> obtenerTodos() async {
    final snapshot = await firestore.collection('facturacion_tickets').get();
    return snapshot.docs
        .map((doc) => FacturacionTicketModel.fromFirestore(doc.id, doc.data()))
        .toList();
  }
}
