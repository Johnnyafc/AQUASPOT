// lib/features/reportes/domain/services/filtro_tabla_service.dart
import '../entities/filtro_tabla_entity.dart';

class FiltroTablaService {
  static List<T> aplicar<T>(
    List<T> filas,
    List<ColumnaTabla<T>> columnas,
    EstadoFiltrosTabla estado,
  ) {
    if (filas.isEmpty) return [];
    if (!estado.hayAlgo) return List<T>.from(filas);

    final colMap = {for (final c in columnas) c.id: c};

    var resultado = filas.where((fila) {
      for (final entry in estado.filtros.entries) {
        final col = colMap[entry.key];
        if (col == null) continue; // Columna desconocida se ignora
        final filtro = entry.value;
        if (!filtro.activo) continue;

        switch (col.tipo) {
          case TipoColumna.categoria:
            if (filtro.valores.isNotEmpty) {
              final rawText = col.texto(fila);
              final val = rawText.isEmpty ? '(Vacías)' : rawText;
              if (!filtro.valores.contains(val)) return false;
            }
          case TipoColumna.fecha:
            if (filtro.desde != null || filtro.hasta != null) {
              final f = col.fecha?.call(fila);
              if (f == null) return false;
              final dia = DateTime(f.year, f.month, f.day);
              if (filtro.desde != null) {
                final diaDesde = DateTime(
                  filtro.desde!.year,
                  filtro.desde!.month,
                  filtro.desde!.day,
                );
                if (dia.isBefore(diaDesde)) return false;
              }
              if (filtro.hasta != null) {
                final diaHasta = DateTime(
                  filtro.hasta!.year,
                  filtro.hasta!.month,
                  filtro.hasta!.day,
                );
                if (dia.isAfter(diaHasta)) return false;
              }
            }
          case TipoColumna.numero:
            if (filtro.minimo != null || filtro.maximo != null) {
              final n = col.numero?.call(fila);
              if (n == null) return false;
              if (filtro.minimo != null && n < filtro.minimo!) return false;
              if (filtro.maximo != null && n > filtro.maximo!) return false;
            }
        }
      }
      return true;
    }).toList();

    final orden = estado.orden;
    if (orden != null && colMap.containsKey(orden.columnaId)) {
      final col = colMap[orden.columnaId]!;
      final asc = orden.sentido == SentidoOrden.ascendente;
      resultado.sort((a, b) {
        switch (col.tipo) {
          case TipoColumna.numero:
            final valA = col.numero?.call(a);
            final valB = col.numero?.call(b);
            if (valA == null && valB == null) return 0;
            if (valA == null) return 1; // null SIEMPRE al final
            if (valB == null) return -1;
            final cmp = valA.compareTo(valB);
            return asc ? cmp : -cmp;
          case TipoColumna.fecha:
            final valA = col.fecha?.call(a);
            final valB = col.fecha?.call(b);
            if (valA == null && valB == null) return 0;
            if (valA == null) return 1; // null SIEMPRE al final
            if (valB == null) return -1;
            final cmp = valA.compareTo(valB);
            return asc ? cmp : -cmp;
          case TipoColumna.categoria:
            final valA = col.texto(a);
            final valB = col.texto(b);
            final cmp = valA.toLowerCase().compareTo(valB.toLowerCase());
            return asc ? cmp : -cmp;
        }
      });
    }

    return resultado;
  }

  static List<String> valoresDisponibles<T>(
    List<T> filas,
    ColumnaTabla<T> c,
  ) {
    final unicos = <String>{};
    for (final f in filas) {
      final txt = c.texto(f);
      unicos.add(txt.isEmpty ? '(Vacías)' : txt);
    }
    final lista = unicos.toList();
    lista.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return lista;
  }

  static String _fmtFecha(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String describir<T>(
    List<ColumnaTabla<T>> columnas,
    EstadoFiltrosTabla estado,
  ) {
    if (!estado.hayAlgo) return '';

    final partes = <String>[];
    for (final col in columnas) {
      final filtro = estado.filtros[col.id];
      if (filtro == null || !filtro.activo) continue;

      if (col.tipo == TipoColumna.categoria && filtro.valores.isNotEmpty) {
        final vals = filtro.valores.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        partes.add('${col.titulo}: ${vals.join(', ')}');
      } else if (col.tipo == TipoColumna.fecha &&
          (filtro.desde != null || filtro.hasta != null)) {
        if (filtro.desde != null && filtro.hasta != null) {
          partes.add(
            '${col.titulo}: ${_fmtFecha(filtro.desde!)} a ${_fmtFecha(filtro.hasta!)}',
          );
        } else if (filtro.desde != null) {
          partes.add('${col.titulo}: desde ${_fmtFecha(filtro.desde!)}');
        } else if (filtro.hasta != null) {
          partes.add('${col.titulo}: hasta ${_fmtFecha(filtro.hasta!)}');
        }
      } else if (col.tipo == TipoColumna.numero &&
          (filtro.minimo != null || filtro.maximo != null)) {
        if (filtro.minimo != null && filtro.maximo != null) {
          partes.add(
            '${col.titulo}: ${filtro.minimo!.toStringAsFixed(2)} a ${filtro.maximo!.toStringAsFixed(2)}',
          );
        } else if (filtro.minimo != null) {
          partes.add('${col.titulo}: min ${filtro.minimo!.toStringAsFixed(2)}');
        } else if (filtro.maximo != null) {
          partes.add('${col.titulo}: max ${filtro.maximo!.toStringAsFixed(2)}');
        }
      }
    }

    if (estado.orden != null) {
      final colOrden = columnas
          .where((c) => c.id == estado.orden!.columnaId)
          .firstOrNull;
      if (colOrden != null) {
        final sentido =
            estado.orden!.sentido == SentidoOrden.ascendente ? 'asc' : 'desc';
        partes.add('Orden: ${colOrden.titulo} $sentido');
      }
    }

    return partes.join(' | ');
  }
}
