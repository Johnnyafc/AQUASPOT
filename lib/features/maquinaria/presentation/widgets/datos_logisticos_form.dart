// lib/features/maquinaria/presentation/widgets/datos_logisticos_form.dart
//
// Vista "datos" de la salida (blueprint 1c, sección 3): movimiento fijo 'Salida a
// camaronera', fecha, máquina, caracol (con '(préstamo)' si esPrestamo), contador,
// camaronera (Autocomplete con texto libre), horómetro y foto (si hay máquina), quién
// reporta y quién recibe, errores de erroresDatos en rojo y botón 'Continuar'.
// Firma elegida (el plano no la fija): recibe el estado y el cubit; las acciones
// llaman directamente a sus métodos. Sin Firebase ni GetIt aquí.
// Con ancho suficiente los campos van en dos columnas; si no, en una.
// En retorno (state.esRetorno): chip 'Retorno de camaronera', las listas de activos solo
// ofrecen state.opcionesRetorno, la camaronera es de solo lectura (se toma de la salida) y
// quién reporta/recibe usan state.candidatosReporta/candidatosRecibe.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:aquaspot_postventa/core/theme/ticket_visual_theme.dart';
import 'package:aquaspot_postventa/features/maquinaria/domain/entities/persona_movimiento.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_cubit.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/cubit/salida_maquinaria_state.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/estilo_maquinaria.dart';
import 'package:aquaspot_postventa/features/maquinaria/presentation/widgets/selector_archivo_widget.dart';

const double _espacio = 12;
const double _anchoDosColumnas = 500;

/// Relleno horizontal total de una tarjeta (16 + 16 de relleno y 2 de borde).
const double _rellenoTarjeta = 34;

class DatosLogisticosForm extends StatelessWidget {
  const DatosLogisticosForm(this.state, this.cubit, {super.key});

  final SalidaMaquinariaState state;
  final SalidaMaquinariaCubit cubit;

  @override
  Widget build(BuildContext context) {
    return ContenidoCentradoMaquinaria(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final relleno = rellenoPaginaMaquinaria(constraints.maxWidth);
          return _Formulario(
            state: state,
            cubit: cubit,
            relleno: relleno,
            anchoDisponible: constraints.maxWidth - relleno.horizontal,
          );
        },
      ),
    );
  }
}

class _Formulario extends StatelessWidget {
  const _Formulario({
    required this.state,
    required this.cubit,
    required this.relleno,
    required this.anchoDisponible,
  });

  final SalidaMaquinariaState state;
  final SalidaMaquinariaCubit cubit;
  final EdgeInsets relleno;
  final double anchoDisponible;

  @override
  Widget build(BuildContext context) {
    final datos = state.datos;
    final config = state.config;
    final maquina = datos.activos.tieneMaquina;
    final anchoTarjeta = anchoDisponible - _rellenoTarjeta;
    final dosColumnas = anchoTarjeta >= _anchoDosColumnas;
    final ancho = dosColumnas ? (anchoTarjeta - _espacio) / 2 : anchoTarjeta;
    final retorno = state.esRetorno;
    final opciones = state.opcionesRetorno;
    // Retorno: solo lo que está en camaronera y ya confirmó su recepción.
    // Salida: el catálogo sin lo que está en camaronera o no disponible.
    final ofrecidos = retorno ? opciones : state.opcionesSalida;
    final maquinas = ofrecidos.maquinas;
    final caracoles = ofrecidos.caracoles;
    final contadores = ofrecidos.contadores;
    final sinActivos = opciones.maquinas.isEmpty &&
        opciones.caracoles.isEmpty &&
        opciones.contadores.isEmpty;
    final pendientes = retorno ? state.pendientesDeConfirmar : const <String>[];

    return ListView(
      padding: relleno,
      children: [
        EncabezadoMaquinaria(
          icono: retorno ? Icons.assignment_return_outlined : Icons.local_shipping_outlined,
          titulo: retorno ? 'Retorno de camaronera' : 'Salida a camaronera',
          subtitulo: retorno
              ? 'Elige lo que regresa. La camaronera viene de la salida.'
              : 'Elige qué activos salen, a qué camaronera y quién los entrega y recibe.',
        ),
        if (retorno && sinActivos)
          const PanelMaquinaria(
            acento: kTicketAlerta,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: kTicketAlerta),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No hay activos en camaronera. El administrador debe registrar el estado inicial.',
                    style: TextStyle(color: kTicketTextoPrincipal),
                  ),
                ),
              ],
            ),
          ),
        if (retorno && pendientes.isNotEmpty)
          PanelMaquinaria(
            acento: kTicketAlerta,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: kTicketAlerta),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Falta que el operador confirme la recepción de: ${pendientes.join(', ')}. '
                    'Mientras no la confirme, no pueden regresar.',
                    style: const TextStyle(color: kTicketTextoPrincipal),
                  ),
                ),
              ],
            ),
          ),
        _GrupoCampos(
          titulo: 'Activos',
          icono: Icons.precision_manufacturing_outlined,
          children: [
            SizedBox(
              width: ancho,
              child: _SelectorSerie(
                etiqueta: 'Máquina',
                valor: datos.activos.serieMaquina,
                series: maquinas,
                textoDe: (serie) => serie,
                onElegir: cubit.elegirMaquina,
              ),
            ),
            SizedBox(
              width: ancho,
              child: _SelectorSerie(
                etiqueta: 'Caracol',
                valor: datos.activos.serieCaracol,
                series: caracoles,
                textoDe: (serie) =>
                    state.esPrestamo(serie) ? '$serie (préstamo)' : serie,
                onElegir: cubit.elegirCaracol,
              ),
            ),
            SizedBox(
              width: ancho,
              child: _SelectorSerie(
                etiqueta: 'Contador',
                valor: datos.activos.serieContador,
                series: contadores,
                textoDe: (serie) => serie,
                onElegir: cubit.elegirContador,
              ),
            ),
          ],
        ),
        _GrupoCampos(
          titulo: 'Fecha y lugar',
          icono: Icons.event_outlined,
          children: [
            SizedBox(
              width: ancho,
              child: _CampoFecha(fecha: datos.fecha, onElegir: cubit.cambiarFecha),
            ),
            SizedBox(
              width: dosColumnas ? ancho : anchoTarjeta,
              child: retorno
                  ? _CampoCamaroneraSoloLectura(camaronera: datos.camaronera)
                  : _CampoCamaronera(
                      camaroneras: config?.camaroneras ?? const [],
                      inicial: datos.camaronera,
                      onCambiar: cubit.cambiarCamaronera,
                    ),
            ),
          ],
        ),
        if (maquina)
          _GrupoCampos(
            titulo: 'Lectura del horómetro',
            icono: Icons.speed_outlined,
            children: [
              SizedBox(
                width: ancho,
                child: _CampoHorometro(
                  inicial: datos.horometro,
                  ultimo: state.ultimoHorometro,
                  onCambiar: cubit.cambiarHorometro,
                ),
              ),
              SizedBox(
                width: ancho,
                child: SelectorArchivoWidget(
                  false,
                  (archivo, _) => cubit.ponerFotoHorometro(archivo),
                  etiqueta: 'Foto del horómetro',
                  archivo: datos.fotoHorometro,
                  onQuitar: () => cubit.ponerFotoHorometro(null),
                  obligatorio: true,
                ),
              ),
            ],
          ),
        _GrupoCampos(
          titulo: 'Responsables',
          icono: Icons.groups_outlined,
          children: [
            SizedBox(
              width: ancho,
              child: _SelectorPersona(
                etiqueta: 'Quién reporta',
                uidElegido: datos.reporta?.uid,
                personas: state.candidatosReporta,
                onElegir: cubit.elegirReporta,
              ),
            ),
            SizedBox(
              width: ancho,
              child: _SelectorPersona(
                etiqueta: 'Quién recibe',
                uidElegido: datos.recibe?.uid,
                personas: state.candidatosRecibe,
                onElegir: cubit.elegirRecibe,
              ),
            ),
          ],
        ),
        if (state.erroresDatos.isNotEmpty)
          PanelMaquinaria(
            acento: kTicketError,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final error in state.erroresDatos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(error, style: const TextStyle(color: kTicketError)),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: cubit.continuarATarjetas,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Continuar'),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

/// Grupo de campos dentro de una tarjeta con título; los campos se acomodan en filas.
class _GrupoCampos extends StatelessWidget {
  const _GrupoCampos({
    required this.titulo,
    required this.icono,
    required this.children,
  });

  final String titulo;
  final IconData icono;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return PanelMaquinaria(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TituloSeccionMaquinaria(titulo, icono: icono),
          Wrap(spacing: _espacio, runSpacing: _espacio + 4, children: children),
        ],
      ),
    );
  }
}

/// Fecha con selector de calendario (conserva la hora que ya tenía).
class _CampoFecha extends StatelessWidget {
  const _CampoFecha({required this.fecha, required this.onElegir});

  final DateTime? fecha;
  final ValueChanged<DateTime> onElegir;

  @override
  Widget build(BuildContext context) {
    final actual = fecha;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _elegirFecha(context, actual, onElegir),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Fecha',
          suffixIcon: Icon(Icons.calendar_today_outlined),
        ),
        child: Text(actual == null ? 'Elegir fecha' : _formatoFecha(actual)),
      ),
    );
  }
}

/// Lista desplegable de series con la opción 'Ninguno'.
class _SelectorSerie extends StatelessWidget {
  const _SelectorSerie({
    required this.etiqueta,
    required this.valor,
    required this.series,
    required this.textoDe,
    required this.onElegir,
  });

  final String etiqueta;
  final String? valor;
  final List<String> series;
  final String Function(String serie) textoDe;
  final ValueChanged<String?> onElegir;

  @override
  Widget build(BuildContext context) {
    final elegida = valor != null && series.contains(valor) ? valor : null;
    return InputDecorator(
      decoration: InputDecoration(labelText: etiqueta),
      isEmpty: elegida == null,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: elegida,
          isExpanded: true,
          isDense: true,
          onChanged: onElegir,
          items: [
            const DropdownMenuItem<String?>(child: Text('Ninguno')),
            for (final serie in series)
              DropdownMenuItem<String?>(value: serie, child: Text(textoDe(serie))),
          ],
        ),
      ),
    );
  }
}

/// Lista desplegable de personas; el valor es su uid.
class _SelectorPersona extends StatelessWidget {
  const _SelectorPersona({
    required this.etiqueta,
    required this.uidElegido,
    required this.personas,
    required this.onElegir,
  });

  final String etiqueta;
  final String? uidElegido;
  final List<PersonaMovimiento> personas;
  final ValueChanged<String> onElegir;

  @override
  Widget build(BuildContext context) {
    final uid = uidElegido;
    final elegido = uid != null && personas.any((p) => p.uid == uid) ? uid : null;
    return InputDecorator(
      decoration: InputDecoration(labelText: etiqueta),
      isEmpty: elegido == null,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: elegido,
          isExpanded: true,
          isDense: true,
          hint: Text(personas.isEmpty ? 'Sin personal con este rol' : 'Elegir persona'),
          onChanged: (nuevo) {
            if (nuevo != null) onElegir(nuevo);
          },
          items: [
            for (final persona in personas)
              DropdownMenuItem<String?>(
                value: persona.uid,
                child: Text(persona.nombre, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
      ),
    );
  }
}

/// Camaronera con sugerencias de la configuración; también acepta texto libre.
class _CampoCamaronera extends StatelessWidget {
  const _CampoCamaronera({
    required this.camaroneras,
    required this.inicial,
    required this.onCambiar,
  });

  final List<String> camaroneras;
  final String inicial;
  final ValueChanged<String> onCambiar;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      initialValue: TextEditingValue(text: inicial),
      optionsBuilder: (valor) {
        final buscado = valor.text.trim().toLowerCase();
        return camaroneras.where((c) => c.toLowerCase().contains(buscado));
      },
      onSelected: onCambiar,
      fieldViewBuilder: (_, controlador, foco, alEnviar) => TextField(
        controller: controlador,
        focusNode: foco,
        decoration: const InputDecoration(
          labelText: 'Camaronera',
          hintText: 'Escribe o elige una opción',
        ),
        onChanged: onCambiar,
        onSubmitted: (_) => alEnviar(),
      ),
    );
  }
}

/// Camaronera del retorno: solo lectura; viene del estado de los activos (no se escribe).
class _CampoCamaroneraSoloLectura extends StatelessWidget {
  const _CampoCamaroneraSoloLectura({required this.camaronera});

  final String camaronera;

  @override
  Widget build(BuildContext context) {
    final vacia = camaronera.isEmpty;
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Camaronera'),
      child: Text(
        vacia ? 'Se toma de la salida' : camaronera,
        style: vacia ? const TextStyle(color: kTicketIcono) : null,
      ),
    );
  }
}

/// Horómetro (o kilometraje): acepta coma o punto decimal y muestra el último registrado.
class _CampoHorometro extends StatelessWidget {
  const _CampoHorometro({
    required this.inicial,
    required this.ultimo,
    required this.onCambiar,
  });

  final double? inicial;
  final double? ultimo;
  final ValueChanged<double?> onCambiar;

  @override
  Widget build(BuildContext context) {
    final valorInicial = inicial;
    final ultimoValor = ultimo;
    return TextFormField(
      initialValue: valorInicial == null ? null : _textoNumero(valorInicial),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: 'Horómetro (o kilometraje)',
        helperText:
            ultimoValor == null ? null : 'Último registrado: ${_textoNumero(ultimoValor)}',
      ),
      onChanged: (texto) => onCambiar(double.tryParse(texto.trim().replaceAll(',', '.'))),
    );
  }
}

Future<void> _elegirFecha(
  BuildContext context,
  DateTime? actual,
  ValueChanged<DateTime> onElegir,
) async {
  final base = actual ?? DateTime.now();
  final elegida = await showDatePicker(
    context: context,
    initialDate: base,
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
  );
  if (elegida == null || !context.mounted) return;
  onElegir(DateTime(elegida.year, elegida.month, elegida.day, base.hour, base.minute));
}

String _formatoFecha(DateTime fecha) =>
    '${_dosDigitos(fecha.day)}/${_dosDigitos(fecha.month)}/${fecha.year}';

String _dosDigitos(int numero) => numero.toString().padLeft(2, '0');

/// Entero sin decimales (2618) o decimal con coma (2618,5).
String _textoNumero(double valor) {
  final texto = valor == valor.truncateToDouble() ? valor.toInt().toString() : valor.toString();
  return texto.replaceAll('.', ',');
}
