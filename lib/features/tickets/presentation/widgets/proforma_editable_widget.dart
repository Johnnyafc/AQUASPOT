// lib/features/tickets/presentation/widgets/proforma_editable_widget.dart
//
// Proforma editable de Comercial (10 columnas). Sin lógica de negocio: las
// reglas viven en ProformaEditableService.
// Ancho < 650 px: tarjetas por línea. Ancho >= 650 px: tabla con scroll horizontal.

import 'package:flutter/material.dart';

import '../../domain/entities/actividad_registrada_entity.dart';
import '../../domain/entities/repuesto_registrado_entity.dart';
import '../../domain/services/proforma_costos_evaluacion_service.dart';
import '../../domain/services/proforma_editable_service.dart';
import 'panel_proforma_costos_evaluacion_widget.dart';

const double _anchoTabla = 1000;
const double _anchoMinimoTabla = 650;
const Color _colorCabecera = Color(0xFFE3EEF7);

String _numero(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);

String _dinero(double? v) => v == null ? '—' : v.toStringAsFixed(2);

class ProformaEditableWidget extends StatelessWidget {
  final ProformaEditable modelo;
  final ResumenProformaCostos resumen;
  final double costoHH;
  final double pvpHH;
  final bool editable;
  final String? avisoBloqueo;
  final VoidCallback onAgregarActividad;
  final ValueChanged<int> onQuitarActividad;
  final ValueChanged<int> onEditarHoras;
  final ValueChanged<int> onAgregarRepuesto;
  final void Function(int destino, int linea) onEditarRepuesto;
  final void Function(int destino, int linea) onQuitarRepuesto;
  final VoidCallback? onDescargarExcel;

  const ProformaEditableWidget({
    super.key,
    required this.modelo,
    required this.resumen,
    required this.costoHH,
    required this.pvpHH,
    required this.editable,
    this.avisoBloqueo,
    required this.onAgregarActividad,
    required this.onQuitarActividad,
    required this.onEditarHoras,
    required this.onAgregarRepuesto,
    required this.onEditarRepuesto,
    required this.onQuitarRepuesto,
    this.onDescargarExcel,
  });

  @override
  Widget build(BuildContext context) {
    final aviso = avisoBloqueo;
    final descargar = onDescargarExcel;
    final hayFilas = modelo.actividades.isNotEmpty || editable;
    // Asistencia en sitio (solo lectura): las mismas filas que calcula el servicio y baja el Excel.
    final filasAsistencia = resumen.filas
        .where((f) =>
            f.tipo == TipoFilaProforma.rubroAsistenciaSitio || f.tipo == TipoFilaProforma.subtotalAsistenciaSitio)
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final tabla = constraints.maxWidth >= _anchoMinimoTabla;

        final secciones = <Widget>[
          if (tabla) const _EncabezadoTabla(),
          for (final e in modelo.actividades.asMap().entries)
            _SeccionActividad(
              tabla: tabla,
              indice: e.key,
              actividad: e.value,
              costoHH: costoHH,
              pvpHH: pvpHH,
              onQuitar: editable ? () => onQuitarActividad(e.key) : null,
              onEditarHoras: editable ? () => onEditarHoras(e.key) : null,
              onAgregarRepuesto: editable ? () => onAgregarRepuesto(e.key) : null,
              onEditarRepuesto: editable ? (linea) => onEditarRepuesto(e.key, linea) : null,
              onQuitarRepuesto: editable ? (linea) => onQuitarRepuesto(e.key, linea) : null,
            ),
          if (filasAsistencia.isNotEmpty) _BloqueAsistenciaSitio(tabla: tabla, filas: filasAsistencia),
        ];

        final cuerpo = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: secciones,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!editable && aviso != null)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(aviso, style: const TextStyle(fontSize: 13)),
              ),
            if (descargar != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: descargar,
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const Text('Descargar Excel'),
                ),
              ),
            if (!hayFilas)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Sin actividades ni repuestos.', style: TextStyle(color: Colors.grey)),
              ),
            if (tabla)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: _anchoTabla, child: cuerpo),
              )
            else
              cuerpo,
            if (editable)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: OutlinedButton.icon(
                  key: const Key('proforma_agregar_actividad'),
                  onPressed: onAgregarActividad,
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar actividad'),
                ),
              ),
            const SizedBox(height: 20),
            TarjetasResumenFinanciero(resumen: resumen),
          ],
        );
      },
    );
  }
}

/// Celda de ancho fijo para la vista de tabla.
class _Celda extends StatelessWidget {
  final double ancho;
  final String texto;
  final bool negrita;
  final bool derecha;

  const _Celda({required this.ancho, required this.texto, this.negrita = false, this.derecha = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ancho,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Text(
          texto,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: derecha ? TextAlign.right : TextAlign.left,
          style: TextStyle(fontSize: 12, fontWeight: negrita ? FontWeight.bold : FontWeight.normal),
        ),
      ),
    );
  }
}

/// Botón pequeño de acción (editar / quitar) que cabe en 36 px.
class _BotonCompacto extends StatelessWidget {
  final IconData icono;
  final String tooltip;
  final VoidCallback? onPressed;

  const _BotonCompacto({super.key, required this.icono, required this.tooltip, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icono, size: 18),
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 36, height: 36),
    );
  }
}

/// Chip de horas; solo es tocable si hay callback (modo editable).
class _ChipHoras extends StatelessWidget {
  final double horas;
  final VoidCallback? onTap;

  const _ChipHoras({super.key, required this.horas, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: _colorCabecera, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_numero(horas)} HH',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          if (onTap != null) const Icon(Icons.edit, size: 12),
        ],
      ),
    );
    if (onTap == null) return chip;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: chip,
    );
  }
}

class _EncabezadoTabla extends StatelessWidget {
  const _EncabezadoTabla();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _colorCabecera,
      child: const Row(
        children: [
          _Celda(ancho: 110, texto: 'CÓDIGO', negrita: true),
          _Celda(ancho: 240, texto: 'DESCRIPCIÓN', negrita: true),
          _Celda(ancho: 90, texto: 'UNIDAD', negrita: true),
          _Celda(ancho: 90, texto: 'CANT.', negrita: true, derecha: true),
          _Celda(ancho: 90, texto: 'COSTO U', negrita: true, derecha: true),
          _Celda(ancho: 100, texto: 'COSTO TOTAL', negrita: true, derecha: true),
          _Celda(ancho: 90, texto: 'PVP U', negrita: true, derecha: true),
          _Celda(ancho: 100, texto: 'PVP TOTAL', negrita: true, derecha: true),
          SizedBox(width: 90),
        ],
      ),
    );
  }
}

class _CabeceraActividad extends StatelessWidget {
  final int indice;
  final ActividadRegistradaEntity actividad;
  final VoidCallback? onQuitar;
  final VoidCallback? onEditarHoras;

  const _CabeceraActividad({
    required this.indice,
    required this.actividad,
    required this.onQuitar,
    required this.onEditarHoras,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${indice + 1} · ${actividad.codigo} · ${actividad.nombre}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
            _ChipHoras(
              key: onEditarHoras == null ? null : Key('proforma_editar_horas_$indice'),
              horas: actividad.horasHombre,
              onTap: onEditarHoras,
            ),
            if (onQuitar != null)
              _BotonCompacto(
                key: Key('proforma_quitar_actividad_$indice'),
                icono: Icons.delete_outline,
                tooltip: 'Quitar actividad',
                onPressed: onQuitar,
              ),
          ],
        ),
      ],
    );
  }
}

class _SeccionActividad extends StatelessWidget {
  final bool tabla;
  final int indice;
  final ActividadRegistradaEntity actividad;
  final double costoHH;
  final double pvpHH;
  final VoidCallback? onQuitar;
  final VoidCallback? onEditarHoras;
  final VoidCallback? onAgregarRepuesto;
  final ValueChanged<int>? onEditarRepuesto;
  final ValueChanged<int>? onQuitarRepuesto;

  const _SeccionActividad({
    required this.tabla,
    required this.indice,
    required this.actividad,
    required this.costoHH,
    required this.pvpHH,
    required this.onQuitar,
    required this.onEditarHoras,
    required this.onAgregarRepuesto,
    required this.onEditarRepuesto,
    required this.onQuitarRepuesto,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: EdgeInsets.all(tabla ? 0 : 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _CabeceraActividad(
              indice: indice,
              actividad: actividad,
              onQuitar: onQuitar,
              onEditarHoras: onEditarHoras,
            ),
            _ListaRepuestos(
              tabla: tabla,
              destino: indice,
              repuestos: actividad.repuestos,
              onEditar: onEditarRepuesto,
              onQuitar: onQuitarRepuesto,
            ),
            _FilaManoObra(
              tabla: tabla,
              horas: actividad.horasHombre,
              costoHH: costoHH,
              pvpHH: pvpHH,
            ),
            if (onAgregarRepuesto != null)
              _BotonAgregarRepuesto(destino: indice, onPressed: onAgregarRepuesto),
          ],
        ),
      ),
    );
  }
}

class _ListaRepuestos extends StatelessWidget {
  final bool tabla;
  final int destino;
  final List<RepuestoRegistradoEntity> repuestos;
  final ValueChanged<int>? onEditar;
  final ValueChanged<int>? onQuitar;

  const _ListaRepuestos({
    required this.tabla,
    required this.destino,
    required this.repuestos,
    required this.onEditar,
    required this.onQuitar,
  });

  @override
  Widget build(BuildContext context) {
    if (repuestos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: Text('Sin repuestos', style: TextStyle(color: Colors.grey, fontSize: 12)),
      );
    }
    final editar = onEditar;
    final quitar = onQuitar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final e in repuestos.asMap().entries)
          _FilaRepuesto(
            tabla: tabla,
            destino: destino,
            linea: e.key,
            repuesto: e.value,
            onEditar: editar == null ? null : () => editar(e.key),
            onQuitar: quitar == null ? null : () => quitar(e.key),
          ),
      ],
    );
  }
}

class _FilaRepuesto extends StatelessWidget {
  final bool tabla;
  final int destino;
  final int linea;
  final RepuestoRegistradoEntity repuesto;
  final VoidCallback? onEditar;
  final VoidCallback? onQuitar;

  const _FilaRepuesto({
    required this.tabla,
    required this.destino,
    required this.linea,
    required this.repuesto,
    required this.onEditar,
    required this.onQuitar,
  });

  @override
  Widget build(BuildContext context) {
    final r = repuesto;
    final acciones = <Widget>[
      if (onEditar != null)
        _BotonCompacto(
          key: Key('proforma_editar_repuesto_${destino}_$linea'),
          icono: Icons.edit_outlined,
          tooltip: 'Editar repuesto',
          onPressed: onEditar,
        ),
      if (onQuitar != null)
        _BotonCompacto(
          key: Key('proforma_quitar_repuesto_${destino}_$linea'),
          icono: Icons.delete_outline,
          tooltip: 'Quitar repuesto',
          onPressed: onQuitar,
        ),
    ];

    if (tabla) {
      return Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Row(
          children: [
            _Celda(ancho: 110, texto: r.codigo, negrita: true),
            _Celda(ancho: 240, texto: r.descripcion),
            _Celda(ancho: 90, texto: r.unidad),
            _Celda(ancho: 90, texto: _numero(r.cantidad), derecha: true),
            _Celda(ancho: 90, texto: _dinero(r.costoUnitario), derecha: true),
            _Celda(ancho: 100, texto: _dinero(r.costoTotal), derecha: true),
            _Celda(ancho: 90, texto: _dinero(r.pvpUnitario), derecha: true),
            _Celda(ancho: 100, texto: _dinero(r.pvpTotal), derecha: true),
            SizedBox(
              width: 90,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: acciones),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.codigo} · ${r.descripcion}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                Text(
                  '${_numero(r.cantidad)} ${r.unidad} · Costo U ${_dinero(r.costoUnitario)} · Total ${_dinero(r.costoTotal)}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'PVP U ${_dinero(r.pvpUnitario)} · Total ${_dinero(r.pvpTotal)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          ...acciones,
        ],
      ),
    );
  }
}

class _FilaManoObra extends StatelessWidget {
  final bool tabla;
  final double horas;
  final double costoHH;
  final double pvpHH;

  const _FilaManoObra({
    required this.tabla,
    required this.horas,
    required this.costoHH,
    required this.pvpHH,
  });

  @override
  Widget build(BuildContext context) {
    final costoTotal = ProformaCostosEvaluacionService.redondear(horas * costoHH);
    final pvpTotal = ProformaCostosEvaluacionService.redondear(horas * pvpHH);

    if (tabla) {
      return Container(
        color: const Color(0xFFF5F5F5),
        child: Row(
          children: [
            const _Celda(ancho: 110, texto: ''),
            const _Celda(ancho: 240, texto: 'MANO DE OBRA', negrita: true),
            const _Celda(ancho: 90, texto: 'HORA/HOMBRE'),
            _Celda(ancho: 90, texto: _numero(horas), derecha: true),
            _Celda(ancho: 90, texto: _dinero(costoHH), derecha: true),
            _Celda(ancho: 100, texto: _dinero(costoTotal), derecha: true),
            _Celda(ancho: 90, texto: _dinero(pvpHH), derecha: true),
            _Celda(ancho: 100, texto: _dinero(pvpTotal), derecha: true),
            const SizedBox(width: 90),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('MANO DE OBRA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          Text(
            '${_numero(horas)} HH · Costo ${_dinero(costoHH)} · Total ${_dinero(costoTotal)}',
            style: const TextStyle(fontSize: 12),
          ),
          Text(
            'PVP ${_dinero(pvpHH)} · Total ${_dinero(pvpTotal)}',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _BotonAgregarRepuesto extends StatelessWidget {
  final int destino;
  final VoidCallback? onPressed;

  const _BotonAgregarRepuesto({required this.destino, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: Key('proforma_agregar_repuesto_$destino'),
        onPressed: onPressed,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Agregar repuesto'),
      ),
    );
  }
}

/// Asistencia en sitio (solo lectura): sale de las filas que ya calcula
/// ProformaCostosEvaluacionService, igual que el Excel. Se define en la Evaluación Técnica.
class _BloqueAsistenciaSitio extends StatelessWidget {
  final bool tabla;
  final List<FilaProformaCostos> filas;

  const _BloqueAsistenciaSitio({required this.tabla, required this.filas});

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('proforma_bloque_asistencia'),
      margin: const EdgeInsets.only(bottom: 12),
      color: const Color(0xFFFFF8E1),
      child: Padding(
        padding: EdgeInsets.all(tabla ? 0 : 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(6, 8, 6, 4),
              child: Text(
                'ASISTENCIA EN SITIO (se define en la Evaluación Técnica)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
            for (final f in filas) _FilaAsistencia(tabla: tabla, fila: f),
          ],
        ),
      ),
    );
  }
}

class _FilaAsistencia extends StatelessWidget {
  final bool tabla;
  final FilaProformaCostos fila;

  const _FilaAsistencia({required this.tabla, required this.fila});

  @override
  Widget build(BuildContext context) {
    final f = fila;
    final subtotal = f.tipo == TipoFilaProforma.subtotalAsistenciaSitio;

    if (tabla) {
      return Container(
        decoration: BoxDecoration(
          border: Border(
            top: subtotal ? BorderSide(color: Colors.amber.shade700) : BorderSide.none,
            bottom: BorderSide(color: Colors.grey.shade300),
          ),
        ),
        child: Row(
          children: [
            const _Celda(ancho: 110, texto: ''),
            _Celda(ancho: 240, texto: f.descripcion, negrita: subtotal),
            _Celda(ancho: 90, texto: f.unidad),
            _Celda(ancho: 90, texto: _numero(f.cantidad ?? 0), derecha: true),
            _Celda(ancho: 90, texto: _dinero(f.costoUnitario), derecha: true),
            _Celda(ancho: 100, texto: _dinero(f.costoTotal), derecha: true, negrita: subtotal),
            _Celda(ancho: 90, texto: _dinero(f.pvpUnitario), derecha: true),
            _Celda(ancho: 100, texto: _dinero(f.pvpTotal), derecha: true, negrita: subtotal),
            const SizedBox(width: 90),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            f.descripcion,
            style: TextStyle(fontWeight: subtotal ? FontWeight.bold : FontWeight.w600, fontSize: 13),
          ),
          Text(
            '${_numero(f.cantidad ?? 0)} ${f.unidad} · Costo U ${_dinero(f.costoUnitario)} · Total ${_dinero(f.costoTotal)}',
            style: const TextStyle(fontSize: 12),
          ),
          Text(
            'PVP U ${_dinero(f.pvpUnitario)} · Total ${_dinero(f.pvpTotal)}',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
