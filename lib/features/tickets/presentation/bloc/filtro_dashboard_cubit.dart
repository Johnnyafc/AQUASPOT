import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:aquaspot_postventa/features/tickets/domain/entities/filtro_dashboard_entity.dart';

class FiltroDashboardCubit extends Cubit<FiltroDashboard> {
  FiltroDashboardCubit() : super(FiltroDashboard.vacio);

  void alternar(CategoriaFiltroDashboard cat, String valor) {
    emit(state.alternar(cat, valor));
  }

  void establecer(CategoriaFiltroDashboard cat, Set<String> valores) {
    emit(state.conValores(cat, valores));
  }

  void limpiarCategoria(CategoriaFiltroDashboard cat) {
    emit(state.conValores(cat, const {}));
  }

  void limpiar() {
    emit(FiltroDashboard.vacio);
  }
}
