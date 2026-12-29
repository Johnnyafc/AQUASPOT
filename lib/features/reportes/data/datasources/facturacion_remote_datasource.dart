// lib/features/reportes/data/datasources/facturacion_remote_datasource.dart
import '../models/facturacion_ticket_model.dart';

abstract class FacturacionRemoteDataSource {
  Future<List<FacturacionTicketModel>> obtenerTodos();
}
