// lib/features/solicitud_materiales/presentation/pages/solicitud_materiales_page.dart
//
// 📝 GENERACIÓN DE SOLICITUD DE MATERIALES (menú → Bodega): arma el formato
// oficial de Solicitud de materiales SIN pasar por un ticket. La fecha es la
// de este momento; el resto del encabezado se llena a mano. Los repuestos se
// buscan en el inventario por código o por descripción (o se agregan "sin
// código"). Al final se descarga el Excel. No guarda nada ni aparta stock.
// Solo dibuja: el estado está en SolicitudMaterialesCubit y las reglas en
// SolicitudMaterialesService.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import '../../../../core/utils/descargador_archivos.dart';
import '../../../../injection_container.dart' as di;
import '../../../inventario/domain/entities/item_inventario_entity.dart';
import '../../domain/entities/solicitud_materiales.dart';
import '../../domain/services/solicitud_materiales_service.dart';
import '../cubit/solicitud_materiales_cubit.dart';

const _color = Color(0xFF2E7D32);
const _naranja = Color(0xFFE65100);
const _xlsx = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const _teclado = TextInputType.numberWithOptions(decimal: true);

typedef _S = SolicitudMaterialesService;

String _numero(double v) => v == v.truncateToDouble() ? v.toInt().toString() : v.toString();

class SolicitudMaterialesPage extends StatelessWidget {
  const SolicitudMaterialesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => di.sl<SolicitudMaterialesCubit>()..iniciar(),
      child: const _Vista(),
    );
  }
}

class _Vista extends StatelessWidget {
  const _Vista();

  @override
  Widget build(BuildContext context) {
    return BlocListener<SolicitudMaterialesCubit, SolicitudMaterialesState>(
      listenWhen: (a, b) => b.error != null && a.error != b.error,
      listener: (context, s) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.error!), backgroundColor: Colors.red));
        context.read<SolicitudMaterialesCubit>().errorMostrado();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Generación de solicitud de materiales'),
          backgroundColor: _color,
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_EncabezadoCard(), _BuscadorCard(), _LineasCard()],
              ),
            ),
          ),
        ),
        bottomNavigationBar: const _BarraDescarga(),
      ),
    );
  }
}

// ------------------------------------------------------------ Encabezado
class _Tarjeta extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final Widget hijo;

  const _Tarjeta({required this.icono, required this.titulo, required this.hijo});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icono, color: _color),
              const SizedBox(width: 8),
              Expanded(child: Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            ]),
            const SizedBox(height: 12),
            hijo,
          ],
        ),
      ),
    );
  }
}

class _EncabezadoCard extends StatelessWidget {
  const _EncabezadoCard();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SolicitudMaterialesCubit>();
    Widget campo(String etiqueta, CampoEncabezado c) => SizedBox(
          width: 300,
          child: TextFormField(
            initialValue: '',
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(labelText: etiqueta, border: const OutlineInputBorder(), isDense: true),
            onChanged: (v) => cubit.cambiarEncabezado(c, v),
          ),
        );

    return _Tarjeta(
      icono: Icons.description_outlined,
      titulo: 'Encabezado',
      hijo: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          SizedBox(
            width: 300,
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Fecha', border: OutlineInputBorder(), isDense: true),
              child: Text(_S.formatearFecha(cubit.ahora)),
            ),
          ),
          campo('Revisión técnica', CampoEncabezado.revisionTecnica),
          campo('Centro de costo', CampoEncabezado.centroCosto),
          campo('Equipo', CampoEncabezado.equipo),
          campo('Proyecto', CampoEncabezado.proyecto),
          campo('Cargo', CampoEncabezado.cargo),
          campo('Serie', CampoEncabezado.serie),
          campo('Consumo / Transferencia', CampoEncabezado.consumoTransferencia),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ Buscador
class _BuscadorCard extends StatefulWidget {
  const _BuscadorCard();

  @override
  State<_BuscadorCard> createState() => _BuscadorCardState();
}

class _BuscadorCardState extends State<_BuscadorCard> {
  final _controlador = TextEditingController();

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  Future<void> _agregarSinCodigo() async {
    final cubit = context.read<SolicitudMaterialesCubit>();
    final datos = await showDialog<({String descripcion, String unidad, double cantidad})>(
      context: context,
      builder: (_) => const _DialogoSinCodigo(),
    );
    if (datos != null) {
      cubit.agregarSinCodigo(descripcion: datos.descripcion, unidad: datos.unidad, cantidad: datos.cantidad);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      icono: Icons.search,
      titulo: 'Buscar en el inventario',
      hijo: BlocBuilder<SolicitudMaterialesCubit, SolicitudMaterialesState>(
        buildWhen: (a, b) =>
            a.cargando != b.cargando ||
            a.errorInventario != b.errorInventario ||
            a.busqueda != b.busqueda ||
            a.resultados != b.resultados ||
            a.lineas != b.lineas,
        builder: (context, s) {
          final cubit = context.read<SolicitudMaterialesCubit>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _controlador,
                decoration: InputDecoration(
                  hintText: 'Código o descripción (ej. filtro aceite)',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: s.busqueda.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _controlador.clear();
                            cubit.buscar('');
                          },
                        ),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: cubit.buscar,
              ),
              const SizedBox(height: 8),
              if (s.cargando) const LinearProgressIndicator(),
              if (s.errorInventario != null)
                Row(children: [
                  const Icon(Icons.error_outline, color: Colors.red),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'No se pudo cargar el inventario, por eso la búsqueda no encuentra nada. '
                      'No agregues como "sin código" un repuesto que sí existe.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: cubit.iniciar,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ])
              else if (!s.cargando && s.busqueda.trim().isEmpty)
                const Text('Escribe para buscar por código o por descripción.', style: TextStyle(color: Colors.black54))
              else if (!s.cargando && s.resultados.isEmpty)
                const Text('Sin resultados. Puedes agregarlo como repuesto sin código.',
                    style: TextStyle(color: Colors.black54))
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: s.resultados.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) => _ResultadoTile(item: s.resultados[i], cubit: cubit),
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _agregarSinCodigo,
                icon: const Icon(Icons.add),
                label: const Text('Agregar repuesto sin código'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ResultadoTile extends StatelessWidget {
  final ItemInventarioEntity item;
  final SolicitudMaterialesCubit cubit;

  const _ResultadoTile({required this.item, required this.cubit});

  @override
  Widget build(BuildContext context) {
    final neto = item.stockNetoDisponible;
    return ListTile(
      dense: true,
      title: Text(item.descripcion, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text.rich(TextSpan(children: [
        TextSpan(text: item.codigo, style: const TextStyle(fontWeight: FontWeight.bold)),
        const TextSpan(text: '  ·  Disponible: '),
        TextSpan(
          text: '${_numero(neto)} ${item.unidad}',
          style: TextStyle(color: neto > 0 ? _color : Colors.red, fontWeight: FontWeight.bold),
        ),
      ])),
      trailing: const Icon(Icons.add_circle_outline, color: _color),
      onTap: () => cubit.agregar(item),
    );
  }
}

class _DialogoSinCodigo extends StatefulWidget {
  const _DialogoSinCodigo();

  @override
  State<_DialogoSinCodigo> createState() => _DialogoSinCodigoState();
}

class _DialogoSinCodigoState extends State<_DialogoSinCodigo> {
  final _descripcion = TextEditingController();
  final _unidad = TextEditingController(text: _S.unidadPorDefecto);
  final _cantidad = TextEditingController(text: '1');
  String? _error;

  @override
  void dispose() {
    _descripcion.dispose();
    _unidad.dispose();
    _cantidad.dispose();
    super.dispose();
  }

  void _aceptar() {
    final cantidad = _S.parsearCantidad(_cantidad.text);
    if (_descripcion.text.trim().isEmpty) {
      setState(() => _error = 'Escribe la descripción.');
    } else if (cantidad == null || cantidad <= 0) {
      setState(() => _error = 'La cantidad debe ser mayor a 0.');
    } else {
      Navigator.pop(context, (descripcion: _descripcion.text.trim(), unidad: _unidad.text.trim(), cantidad: cantidad));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Repuesto sin código'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _descripcion,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Descripción', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _unidad,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Unidad', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _cantidad,
                  keyboardType: _teclado,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                  decoration: const InputDecoration(labelText: 'Cantidad', border: OutlineInputBorder()),
                ),
              ),
            ]),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _aceptar, child: const Text('Agregar')),
      ],
    );
  }
}

// ------------------------------------------------------------ Repuestos de la solicitud
class _LineasCard extends StatelessWidget {
  const _LineasCard();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SolicitudMaterialesCubit, SolicitudMaterialesState>(
      buildWhen: (a, b) => a.lineas != b.lineas,
      builder: (context, s) {
        final cubit = context.read<SolicitudMaterialesCubit>();
        final problema = s.lineas.isEmpty ? null : _S.validar(s.lineas);
        return _Tarjeta(
          icono: Icons.list_alt,
          titulo: 'Repuestos de la solicitud (${s.lineas.length})',
          hijo: s.lineas.isEmpty
              ? const Text('Aún no hay repuestos. Búscalos arriba o agrégalos sin código.',
                  style: TextStyle(color: Colors.black54))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < s.lineas.length; i++) ...[
                      if (i > 0) const Divider(height: 16),
                      _LineaFila(
                        key: ValueKey(s.lineas[i].esSinCodigo
                            ? 'sc|${s.lineas[i].descripcion}|${s.lineas[i].unidad}'
                            : 'cod|${s.lineas[i].codigo}'),
                        linea: s.lineas[i],
                        indice: i,
                        cubit: cubit,
                      ),
                    ],
                    if (problema != null) ...[
                      const SizedBox(height: 8),
                      Text(problema, style: const TextStyle(color: Colors.red)),
                    ],
                  ],
                ),
        );
      },
    );
  }
}

class _LineaFila extends StatelessWidget {
  final LineaSolicitud linea;
  final int indice;
  final SolicitudMaterialesCubit cubit;

  const _LineaFila({super.key, required this.linea, required this.indice, required this.cubit});

  @override
  Widget build(BuildContext context) {
    final supera = _S.superaStock(linea);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                linea.esSinCodigo ? 'SIN CÓDIGO' : linea.codigo,
                style: TextStyle(fontWeight: FontWeight.bold, color: linea.esSinCodigo ? _naranja : Colors.black87),
              ),
              Text(linea.descripcion),
              if (!linea.esSinCodigo && linea.stockDisponible != null)
                Text(
                  supera
                      ? 'Pides más que el disponible (${_numero(linea.stockDisponible!)} ${linea.unidad}). Se puede generar igual.'
                      : 'Disponible: ${_numero(linea.stockDisponible!)} ${linea.unidad}',
                  style: TextStyle(fontSize: 12, color: supera ? Colors.red : Colors.black54),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 110,
          child: _CampoCantidad(
            cantidad: linea.cantidad,
            unidad: linea.unidad,
            onCambio: (v) => cubit.cambiarCantidad(indice, v),
          ),
        ),
        IconButton(
          tooltip: 'Quitar',
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: () => cubit.quitar(indice),
        ),
      ],
    );
  }
}

/// Cantidad editable. Se actualiza sola si la línea cambia por fuera (por
/// ejemplo al agregar otra vez el mismo código), sin pisar lo que se escribe.
class _CampoCantidad extends StatefulWidget {
  final double cantidad;
  final String unidad;
  final ValueChanged<double> onCambio;

  const _CampoCantidad({required this.cantidad, required this.unidad, required this.onCambio});

  @override
  State<_CampoCantidad> createState() => _CampoCantidadState();
}

class _CampoCantidadState extends State<_CampoCantidad> {
  late final TextEditingController _controlador = TextEditingController(text: _numero(widget.cantidad));

  @override
  void didUpdateWidget(covariant _CampoCantidad old) {
    super.didUpdateWidget(old);
    final escrito = _S.parsearCantidad(_controlador.text) ?? 0;
    if (escrito != widget.cantidad) _controlador.text = _numero(widget.cantidad);
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controlador,
      keyboardType: _teclado,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: 'Cantidad',
        suffixText: widget.unidad,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      onChanged: (t) => widget.onCambio(_S.parsearCantidad(t) ?? 0),
    );
  }
}

// ------------------------------------------------------------ Descarga
class _BarraDescarga extends StatelessWidget {
  const _BarraDescarga();

  Future<void> _descargar(BuildContext context) async {
    final cubit = context.read<SolicitudMaterialesCubit>();
    final mensajes = ScaffoldMessenger.of(context);
    final excel = cubit.generarExcel();
    if (excel == null) return;
    try {
      var listo = false;
      if (soportaDescarga) {
        listo = await descargarArchivo(bytes: excel.bytes, nombre: excel.nombre, tipoContenido: _xlsx);
      }
      if (!listo) await Printing.sharePdf(bytes: excel.bytes, filename: excel.nombre);
      mensajes.showSnackBar(SnackBar(content: Text('Excel generado: ${excel.nombre}'), backgroundColor: _color));
    } catch (_) {
      mensajes.showSnackBar(const SnackBar(content: Text('No se pudo descargar el Excel.'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SolicitudMaterialesCubit, SolicitudMaterialesState>(
      buildWhen: (a, b) => a.lineas != b.lineas,
      builder: (context, s) => SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.black12)),
          ),
          child: Row(
            children: [
              Expanded(child: Text('${s.lineas.length} repuesto(s) en la solicitud')),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _color),
                onPressed: s.puedeGenerar ? () => _descargar(context) : null,
                icon: const Icon(Icons.download),
                label: const Text('Descargar Excel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
