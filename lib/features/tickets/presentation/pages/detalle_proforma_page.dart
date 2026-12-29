import 'package:aquaspot_postventa/core/enum/ticket_enums.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:aquaspot_postventa/features/auth/presentation/bloc/auth_state.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/ticket_event.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/widgets/panel_documentos_comerciales.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/ticket_entity.dart';
import '../bloc/ticket_bloc.dart';
import '../bloc/ticket_state.dart';
import '../widgets/full_photo_widget.dart';
// 🔌 IMPORTACIÓN DEL NUEVO MÓDULO INDUSTRIAL
import '../widgets/modal_aprobacion_comercial.dart';
import '../widgets/copy_icon_button_widget.dart';
import '../widgets/tarjeta_no_requiere_compras_widget.dart';
import '../widgets/codigos_creados_costos_widget.dart';
import '../widgets/panel_proforma_costos_evaluacion_widget.dart';
import '../../../catalogo/domain/services/costo_repuesto_service.dart';
import '../../domain/services/creacion_codigos_venta_service.dart';
// Importa tus dependencias necesarias

class DetalleProformaPage extends StatelessWidget {
  final TicketEntity ticket;

  const DetalleProformaPage({super.key, required this.ticket});

  // 🧾 Venta con repuestos que no están en el sistema: antes de la OV, el
  // cliente acepta la proforma y Costos crea los códigos.
  void _confirmarAceptacionCliente(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿El cliente aceptó la proforma?'),
        content: const Text(
          'El requerimiento pasará a Costos para crear los códigos de los repuestos que no están en el sistema. '
          'Cuando Costos termine, volverá aquí para registrar la Orden de Venta.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              final auth = context.read<AuthBloc>().state;
              context.read<TicketBloc>().add(ConfirmarAceptacionClienteVentaEvent(
                    ticketId: ticket.id,
                    nombreUsuario: auth is Authenticated ? auth.usuario.nombre : 'DESCONOCIDO',
                    rolUsuario: auth is Authenticated ? auth.usuario.rol.name.toUpperCase() : 'SIN_ROL',
                  ));
            },
            child: const Text('Sí, el cliente aceptó'),
          ),
        ],
      ),
    );
  }

  // ⚙️ SUBRUTINA: Modal de confirmación para MODIFICAR o ANULAR (Rechazos)
void _mostrarDialogoAccion(BuildContext context, String accion) {
  print("estamos en anular");
    if (accion == 'ANULAR') {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('⚠️ Confirmación de Seguridad'),
          content: const Text('¿Está seguro de anular este ticket? Esta acción es irreversible y quedará registrada en el historial.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(ctx); // Cerramos el dialogo
                _ejecutarAnulacion(context); // Disparamos la lógica al BLoC
              },
              child: const Text('Confirmar Anulación', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }else if (accion == 'MODIFICAR') {
    // 🛠️ Controlador para capturar la justificación del operador
    final TextEditingController observacionController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false, // Evita cierres accidentales tocando fuera
      builder: (ctx) => AlertDialog(
        title: const Text('🔄 Reversar a Comercial'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'El ticket regresará a estado Comercial para su modificación. '
              'Ingrese el motivo (Obligatorio para auditoría):'
            ),
            const SizedBox(height: 12),
            TextField(
              controller: observacionController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Motivo de modificación',
                hintText: 'Ej. Corrección de precios en motor...',
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () {
              final observacion = observacionController.text.trim();
              
              // ⚠️ HARD STOP: Validación innegociable
              if (observacion.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('❌ ERROR: La observación es obligatoria para la auditoría.'),
                    backgroundColor: Colors.red,
                  ),
                );
                return; // Cortocircuito, no avanza.
              }

              Navigator.pop(ctx); // Cerramos el modal
              _ejecutarModificacion(context, observacion); // Disparamos al BLoC
            },
            child: const Text('Confirmar Modificación', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  }


  void _ejecutarModificacion(BuildContext context, String observacion) {
  // ⚠️ ATENCIÓN ARQUITECTO: 
  // 'widget.ticket' asume que este Stateful/Stateless widget recibe el ticket actual.
  // Los campos 'nombreUsuario' y 'rolUsuario' idealmente deben venir de su AuthBloc o Singleton de sesión.
     final authState = context.read<AuthBloc>().state;
    String nombreOperario = 'SISTEMA';
    String rolOperario = 'DESCONOCIDO';
    
    if (authState is Authenticated) {
      nombreOperario = authState.usuario.nombre; 
      rolOperario = authState.usuario.rol.name.toUpperCase();
    }
  context.read<TicketBloc>().add(
    ReversarAComercialEvent( 
      ticketActual: ticket, // Reemplace con la variable que contenga su ticket en esta vista
      observacion: observacion,
      nombreUsuario:nombreOperario , // 🚨 TODO: Conectar con datos de sesión reales
      rolUsuario: rolOperario,        // 🚨 TODO: Conectar con datos de sesión reales
    ),
  );
}

  void _ejecutarAnulacion(BuildContext context) {
  // 1. Extracción de Telemetría de Auth
  final authState = context.read<AuthBloc>().state;
  
  // 2. CORRECCIÓN: Usamos 'ticket' directamente (la propiedad del widget) 
  // en lugar de depender de 'context.read<TicketBloc>().state.currentTicket'
  // Si el widget tiene el objeto 'ticket', úselo:
  final ticketActual = ticket; 

  // 3. Validación de Auth
  if (authState is! Authenticated) {
     ScaffoldMessenger.of(context).showSnackBar(
       const SnackBar(content: Text('Error: No se puede auditar la acción sin usuario activo.')),
     );
     return;
  }

  print("Estamos bloc.");
  
  // 4. Disparo del Evento
  context.read<TicketBloc>().add(AnularTicketEvent(
    ticket: ticketActual,
    nombreUsuario: authState.usuario.nombre,
    rolUsuario: authState.usuario.rol.name.toUpperCase(), 
  ));
}

@override
  Widget build(BuildContext context) {
    return BlocListener<TicketBloc, TicketState>(
      listenWhen: TicketState.esCambioPropio,
      listener: (context, state) {
        if (state.status == TicketStatus.operationSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message), 
              backgroundColor: Colors.green, 
              duration: const Duration(seconds: 2)
            )
          );
          // Retiramos la pantalla HMI y devolvemos al usuario
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
        } else if (state.status == TicketStatus.error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red)
          );
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7F6),
        appBar: AppBar(
          title: Text('Proforma: ${ticket.id}', style: const TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        // 📋 SELECCIÓN DE TEXTO: para poder subrayar y copiar cualquier dato
        // de esta pantalla con el mouse.
        body: SelectionArea(
          child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ==========================================
              // 🚨 ALERTA: ESTE TICKET NO NECESITA COMPRAS
              // ==========================================
              TarjetaNoRequiereComprasWidget(ticket: ticket),

              // 🧾 Venta: códigos pendientes / creados por Costos
              CodigosCreadosCostosWidget(ticket: ticket),

              // ==========================================
              // 🚨 ENCLAVAMIENTO VISUAL DE FACTURACIÓN
              // ==========================================
              _buildAlarmaFacturacion(),

              const Text("Datos del Requerimiento", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF003366))),
              const SizedBox(height: 12),
              _buildDataCard(context),
              const SizedBox(height: 24),
              if (ticket.evaluacionTecnica != null &&
                  CostoRepuestoService.aplicaParaEquipo(ticket.equipo.name)) ...[
                const Text("Proforma de Costos y PVP",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF003366))),
                const SizedBox(height: 12),
                PanelProformaCostosEvaluacionWidget.desdeEvaluacion(
                    evaluacion: ticket.evaluacionTecnica!),
                const SizedBox(height: 24),
              ],
              const Text("Evidencia Fotográfica", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF003366))),
              const SizedBox(height: 12),
              _buildEvidenciasCard(context),
              const SizedBox(height: 24),
              const Text("Carga Documental (Cotización)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF003366))),
              const SizedBox(height: 12),
              PanelDocumentosComerciales(urls: ticket.proforma?.pdfUrls ?? []),
              const SizedBox(height: 24),
              const Text("Trazabilidad y Auditoría", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF003366))),
              const SizedBox(height: 12),
              _buildTimelineCard(context),
            ],
          ),
          ),
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
          ),
          child: SafeArea(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _mostrarDialogoAccion(context, 'MODIFICAR'),
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Modificar'),
                ),
                // 🧾 Venta con repuestos fuera del sistema: primero "Cliente
                // aceptó" (→ Costos); la OV recién cuando hay códigos.
                if (CreacionCodigosVentaService.requiereCreacionCodigos(ticket))
                  ElevatedButton.icon(
                    onPressed: () => _confirmarAceptacionCliente(context),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                    icon: const Icon(Icons.how_to_reg, size: 18),
                    label: const Text('Cliente aceptó'),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: () => ModalAprobacionComercial.show(context, ticket),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Aceptar'),
                  ),
                ElevatedButton.icon(
                  onPressed: () => _mostrarDialogoAccion(context, 'ANULAR'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                  icon: const Icon(Icons.cancel, size: 18),
                  label: const Text('Anular'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


Widget _buildAlarmaFacturacion() {
    // Si no es garantía, la válvula permanece cerrada y no dibuja nada
    if (ticket.tipoRequerimiento != TipoRequerimiento.reclamoGarantia) {
      return const SizedBox.shrink();
    }

    final String responsable = ticket.responsableFacturacionLegible;

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        border: Border.all(color: Colors.orange.shade800, width: 2),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.orange.withOpacity(0.15), blurRadius: 8, offset: const Offset(0, 4)),
        ]
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.orange.shade900, size: 40),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ATENCIÓN: TICKET DE GARANTÍA', 
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade900, fontSize: 16)
                ),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                    children: [
                      const TextSpan(text: 'La facturación de esta orden recae sobre: '),
                      TextSpan(
                        text: responsable,
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange.shade900, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataCard(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDatoRow(context, 'Estado Actual:', ticket.estadoActual.name.toUpperCase()),
            const Divider(),
            _buildDatoRow(context, 'Equipo:', ticket.equipo.name.toUpperCase()),
            _buildDatoRow(context, 'Lugar de recepción:', ticket.sede.name.toUpperCase()),
            const Divider(),
            _buildDatoRow(context, 'Cliente:', ticket.clienteId),
            _buildDatoRow(context, 'Campamento:', ticket.campamento),
            _buildDatoRow(context, 'Contacto:', '${ticket.nombreContacto} (${ticket.telefonoContacto})'),
            const Divider(),
            Row(
              children: [
                const Expanded(child: Text('Falla Reportada:', style: TextStyle(color: Colors.grey, fontSize: 12))),
                CopyIconButtonWidget(etiqueta: 'Falla Reportada', valor: ticket.fallaReportada),
              ],
            ),
            const SizedBox(height: 4),
            Text(ticket.fallaReportada, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildEvidenciasCard(BuildContext context) {
    if (ticket.fotosUrls.isEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: Text('Sin evidencia fotográfica.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic))),
        ),
      );
    }
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: ticket.fotosUrls.length,
            itemBuilder: (context, index) {
              return GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FullPhotoPage(imageUrl: ticket.fotosUrls[index]))),
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  width: 120,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ticket.fotosUrls[index].toLowerCase().contains('.mp4')
                        ? Container(
                            color: Colors.black87,
                            child: const Center(
                              child: Icon(Icons.videocam, color: Colors.white, size: 40),
                            ),
                          )
                        : Image.network(ticket.fotosUrls[index], fit: BoxFit.cover),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineCard(BuildContext context) {
    final eventosOrdenados = List.from(ticket.historialEventos)..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: eventosOrdenados.map((evento) {
            final fechaStr = evento.timestamp.toString().substring(0, 16);

            // 📋 Igual que en detalle_ticket_page: copiamos lo que viene
            // después del separador (".", o ":" si está más a la derecha).
            final indicePunto = evento.accion.lastIndexOf('.');
            final indiceDosPuntos = evento.accion.lastIndexOf(':');
            final indiceSeparador = indicePunto > indiceDosPuntos ? indicePunto : indiceDosPuntos;
            final valorCopiable = indiceSeparador != -1
                ? evento.accion.substring(indiceSeparador + 1).trim()
                : '';
            final tieneDatoCopiable = valorCopiable.isNotEmpty;
            final etiquetaCopiable = tieneDatoCopiable
                ? evento.accion.substring(0, indiceSeparador).trim()
                : '';

            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.adjust, color: Color(0xFF005A9C), size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(evento.accion, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            ),
                            if (tieneDatoCopiable)
                              CopyIconButtonWidget(etiqueta: etiquetaCopiable, valor: valorCopiable),
                          ],
                        ),
                        Text('Operador: ${evento.usuarioNombre} [${evento.usuarioRol}]', style: const TextStyle(fontSize: 13)),
                        Text('Marca de tiempo: $fechaStr', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDatoRow(BuildContext context, String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(etiqueta, style: const TextStyle(color: Colors.grey, fontSize: 13))),
          Expanded(flex: 3, child: Text(valor, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
          CopyIconButtonWidget(etiqueta: etiqueta, valor: valor),
        ],
      ),
    );
  }
}