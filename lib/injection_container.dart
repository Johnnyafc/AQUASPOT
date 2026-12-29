// lib/injection_container.dart

import 'package:aquaspot_postventa/features/auth/domain/usecases/verificar_sesion_usecase.dart';
import 'package:aquaspot_postventa/features/clientes/data/datasources/cliente_remote_datasource.dart';
import 'package:aquaspot_postventa/features/clientes/data/datasources/cliente_remote_datasource_impl.dart';
import 'package:aquaspot_postventa/features/clientes/data/repositories/cliente_repository_impl.dart';
import 'package:aquaspot_postventa/features/clientes/domain/repositories/cliente_repository.dart';
import 'package:aquaspot_postventa/features/clientes/domain/usecases/actualizar_cliente_usecase.dart';
import 'package:aquaspot_postventa/features/clientes/domain/usecases/obtener_todos_clientes_usecase.dart';
import 'package:aquaspot_postventa/features/clientes/domain/usecases/registrar_cliente_usecase.dart';
import 'package:aquaspot_postventa/features/clientes/presentation/bloc/cliente_bloc.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/SubirOrdenVentaUseCase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/escuchar_estado_excel_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_documento_comercial_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_documento_evaluacion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_orden_compra_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/finalizar_evaluacion_venta_repuesto_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/registrar_cotizacion_compras_venta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/guardar_repuestos_venta_comercial_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/confirmar_aceptacion_cliente_venta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/registrar_codigos_creados_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cerrar_entrega_venta_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_check_liberacion_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/sincronizar_reserva_stock_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cambios_despacho_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/cambios_taller_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/crear_mantenimiento_interno_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_catalogo_activos_mantenimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/borrador_usecases.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/obtener_ticket_por_id_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/borrador_repository.dart';
import 'package:aquaspot_postventa/features/tickets/data/repositories/borrador_repository_impl.dart';
import 'package:aquaspot_postventa/features/tickets/domain/repositories/catalogo_activos_mantenimiento_repository.dart';
import 'package:aquaspot_postventa/features/tickets/data/datasources/catalogo_activos_mantenimiento_remote_datasource.dart';
import 'package:aquaspot_postventa/features/tickets/data/repositories/catalogo_activos_mantenimiento_repository_impl.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/adjuntar_evidencias_mantenimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/mantenimiento_interno_cubit.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/subir_archivo_adjunto_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/guardar_evaluacion_mantenimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/evaluacion_mantenimiento_cubit.dart';
import 'package:aquaspot_postventa/features/tickets/domain/usecases/registrar_codigos_mantenimiento_usecase.dart';
import 'package:aquaspot_postventa/features/tickets/presentation/bloc/creacion_codigos_mantenimiento_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'core/services/copia_local_navegador.dart';
import 'core/services/copia_local_service.dart';
import 'core/services/emulador_firebase.dart';
import 'core/network/network_info.dart';
import 'core/services/pdf_service.dart';

// --- FEATURE: TICKETS ---
import 'features/tickets/data/datasources/ticket_remote_datasource_impl.dart';
import 'features/tickets/data/datasources/webhook_remote_datasource.dart';
import 'features/tickets/data/datasources/storage_remote_datasource.dart';
import 'features/tickets/data/datasources/storage_remote_datasource_impl.dart';
import 'features/tickets/data/datasources/ticket_remote_datasource.dart';
import 'features/tickets/data/repositories/ticket_repository_impl.dart';
import 'features/tickets/domain/repositories/ticket_repository.dart';
import 'features/tickets/domain/usecases/ActualizarTicketUseCase.dart';
import 'features/tickets/domain/usecases/solicitar_acta_servidor_usecase.dart';
import 'features/tickets/domain/usecases/solicitar_informe_servidor_usecase.dart';
import 'features/tickets/domain/usecases/crear_ticket_usecase.dart';
import 'features/tickets/domain/usecases/subir_evidencia_usecase.dart';
import 'features/tickets/domain/usecases/subir_acta_pdf_usecase.dart'; 
import 'features/tickets/domain/usecases/notificar_y_generar_acta_usecase.dart';
import 'features/tickets/domain/usecases/obtener_clientes_usecase.dart';
import 'features/tickets/domain/usecases/obtener_tickets_usecase.dart'; 
import 'features/tickets/domain/usecases/escuchar_tickets_usecase.dart';
import 'features/tickets/domain/usecases/generar_acta_pdf_usecase.dart';
import 'features/tickets/presentation/bloc/ticket_bloc.dart';

// --- FEATURE: AUTH ---
import 'features/auth/data/datasources/auth_remote_datasource.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/domain/usecases/cerrar_sesion_usecase.dart';
import 'features/auth/domain/usecases/iniciar_sesion_usecase.dart';
import 'features/auth/domain/usecases/registrar_usuario_usecase.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
// --- FEATURE: CLIENTES (Las rutas que definimos) ---

// --- FEATURE: CATALOGO ---
import 'features/catalogo/data/datasources/catalogo_remote_datasource.dart';
import 'features/catalogo/data/repositories/catalogo_repository_impl.dart';
import 'features/catalogo/domain/repositories/catalogo_repository.dart';
import 'features/catalogo/domain/usecases/catalogo_usecases.dart';
import 'features/catalogo/presentation/bloc/catalogo_bloc.dart';

// --- FEATURE: PLAN PREVENTIVO ---
import 'features/plan_preventivo/data/datasources/plan_preventivo_remote_datasource.dart';
import 'features/plan_preventivo/data/repositories/plan_preventivo_repository_impl.dart';
import 'features/plan_preventivo/domain/repositories/plan_preventivo_repository.dart';
import 'features/plan_preventivo/domain/usecases/plan_preventivo_usecases.dart';
import 'features/plan_preventivo/presentation/bloc/plan_preventivo_cubit.dart';
import 'features/asistencia_sitio/data/datasources/sectores_asistencia_remote_datasource.dart';
import 'features/asistencia_sitio/data/repositories/sectores_asistencia_repository_impl.dart';
import 'features/asistencia_sitio/domain/repositories/sectores_asistencia_repository.dart';
import 'features/asistencia_sitio/domain/usecases/sectores_asistencia_usecases.dart';
import 'features/asistencia_sitio/presentation/bloc/sectores_asistencia_cubit.dart';
import 'features/asistencia_sitio/presentation/cubit/asistencia_sitio_evaluacion_cubit.dart';

// --- FEATURE: INVENTARIO ---
import 'features/inventario/data/datasources/inventario_remote_datasource.dart';
import 'features/inventario/data/datasources/inventario_remote_datasource_impl.dart';
import 'features/inventario/data/repositories/inventario_repository_impl.dart';
import 'features/inventario/domain/repositories/inventario_repository.dart';
import 'features/solicitud_materiales/presentation/cubit/solicitud_materiales_cubit.dart';
import 'features/inventario/domain/usecases/cargar_stock_desde_excel_usecase.dart';
import 'features/inventario/domain/usecases/obtener_stock_inventario_usecase.dart';
import 'features/inventario/domain/usecases/consultar_stock_items_usecase.dart';
import 'features/inventario/domain/usecases/escuchar_stock_inventario_usecase.dart';
import 'features/tickets/domain/usecases/escuchar_reservas_activas_usecase.dart';
import 'features/tickets/presentation/bloc/reservas_stock_cubit.dart';
import 'features/tickets/presentation/bloc/subida_trabajo_cubit.dart';
import 'features/inventario/presentation/bloc/inventario_bloc.dart';

// --- FEATURE: REPORTES ---
import 'features/reportes/data/datasources/facturacion_remote_datasource.dart';
import 'features/reportes/data/datasources/facturacion_remote_datasource_impl.dart';
import 'features/reportes/data/repositories/facturacion_repository_impl.dart';
import 'features/reportes/domain/repositories/facturacion_repository.dart';
import 'features/reportes/domain/usecases/obtener_facturacion_usecase.dart';
import 'features/reportes/presentation/bloc/reporte_semanal_cubit.dart';
import 'features/maquinaria/data/datasources/maquinaria_remote_datasource.dart';
import 'features/maquinaria/data/datasources/maquinaria_remote_datasource_impl.dart';
import 'features/maquinaria/data/repositories/maquinaria_repository_impl.dart';
import 'features/maquinaria/domain/repositories/maquinaria_repository.dart';
import 'features/maquinaria/domain/usecases/confirmar_recepcion_usecase.dart';
import 'features/maquinaria/domain/usecases/generar_requerimiento_usecase.dart';
import 'features/maquinaria/domain/usecases/cambiar_disponibilidad_activo_usecase.dart';
import 'features/maquinaria/domain/usecases/anular_ot_discrepancia_usecase.dart';
import 'features/maquinaria/domain/usecases/accesorios_faltantes_usecases.dart';
import 'features/maquinaria/domain/usecases/listar_discrepancias_pendientes_usecase.dart';
import 'features/maquinaria/domain/usecases/reportar_discrepancia_usecase.dart';
import 'features/maquinaria/domain/usecases/resolver_discrepancia_usecase.dart';
import 'features/maquinaria/domain/usecases/guardar_estado_activo_usecase.dart';
import 'features/maquinaria/domain/usecases/preparar_requerimientos_usecase.dart';
import 'features/tickets/domain/usecases/anular_requerimiento_inspeccion_usecase.dart';
import 'features/tickets/domain/usecases/dar_de_baja_componente_usecase.dart';
import 'features/maquinaria/domain/usecases/listar_activos_en_camaronera_usecase.dart';
import 'features/maquinaria/domain/usecases/listar_estados_activos_usecase.dart';
import 'features/maquinaria/domain/usecases/listar_movimientos_activo_usecase.dart';
import 'features/maquinaria/domain/usecases/listar_movimientos_entre_usecase.dart';
import 'features/maquinaria/domain/usecases/obtener_salidas_referencia_usecase.dart';
import 'features/maquinaria/domain/usecases/listar_recepciones_pendientes_usecase.dart';
import 'features/maquinaria/domain/usecases/obtener_configuracion_maquinaria_usecase.dart';
import 'features/maquinaria/domain/usecases/obtener_personal_por_rol_usecase.dart';
import 'features/maquinaria/domain/usecases/obtener_ultimo_horometro_usecase.dart';
import 'features/maquinaria/domain/usecases/registrar_movimiento_usecase.dart';

final sl = GetIt.instance;

/// Va antes que [init]: la copia local se prepara antes de usar Firestore.
Future<void> initCopiaLocal() async {
  sl.registerSingleton(CopiaLocalService(const CopiaLocalNavegador()));
}

Future<void> init() async {
  // ===========================================================================
  // 1. EXTERNAL (Dependencias de Terceros)
  // ===========================================================================
  final firestore = FirebaseFirestore.instance;
  final firebaseAuth = FirebaseAuth.instance;

  sl.registerLazySingleton(() => firestore);
  sl.registerLazySingleton(() => firebaseAuth);
  sl.registerLazySingleton(() => Dio());
  sl.registerLazySingleton(() => FirebaseStorage.instance);

  // ===========================================================================
  // 2. CORE (Servicios de Infraestructura Base)
  // ===========================================================================
  sl.registerLazySingleton<NetworkInfo>(
      () => EmuladorFirebase.activo ? const RedEmulador() : NetworkInfoImpl.conDio(sl()));
  sl.registerLazySingleton(() => PdfService());

  // ===========================================================================
  // 3. CAPA DE DATOS (DataSources & Repositories)
  //    (Nota Industrial: Primero se registran las fuentes, luego los repos)
  // ===========================================================================
  
  // --- TICKETS ---
  sl.registerLazySingleton<TicketRemoteDataSource>(
    () => TicketRemoteDataSourceImpl(firestore: sl(), copiaLocal: sl()),
  );
  sl.registerLazySingleton<WebhookRemoteDataSource>(
    () => WebhookRemoteDataSourceImpl(dio: sl()),
  );
  sl.registerLazySingleton<StorageRemoteDataSource>(
    () => StorageRemoteDataSourceImpl(storage: sl<FirebaseStorage>()),
  );
  sl.registerLazySingleton(() => CatalogoActivosMantenimientoRemoteDataSource(firestore: sl()));
  sl.registerLazySingleton<IBorradorRepository>(() => BorradorRepositoryImpl());
  sl.registerLazySingleton<ICatalogoActivosMantenimientoRepository>(
    () => CatalogoActivosMantenimientoRepositoryImpl(dataSource: sl()),
  );
  sl.registerLazySingleton<ITicketRepository>(
    () => TicketRepositoryImpl(
      firebaseDataSource: sl(),
      webhookDataSource: sl(),
      storageDataSource: sl(),
      networkInfo: sl(),
      pdfService: sl(), 
    ),
  );

  // --- AUTH ---
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(firebaseAuth: sl(), firestore: sl(), copiaLocal: sl()),
  );

  sl.registerLazySingleton(() => VerificarSesionUseCase(sl()));

  
  
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl(),
      networkInfo: sl(),
      firebaseAuth: sl(),
    ),
  );

  // --- CLIENTES ---
  // ⚙️ CORRECCIÓN: Faltaba registrar la fuente de datos física antes del repositorio
  sl.registerLazySingleton<ClienteRemoteDataSource>(
    () => ClienteRemoteDataSourceImpl(firestore: sl()),
  );
  sl.registerLazySingleton<ClienteRepository>(
    () => ClienteRepositoryImpl(remoteDataSource: sl()),
  );

  // --- CATALOGO ---
  sl.registerLazySingleton<CatalogoRemoteDataSource>(
    () => CatalogoRemoteDataSourceImpl(firestore: sl()),
  );
  sl.registerLazySingleton<CatalogoRepository>(
    () => CatalogoRepositoryImpl(remoteDataSource: sl()),
  );

  // --- PLAN PREVENTIVO ---
  sl.registerLazySingleton<PlanPreventivoRemoteDataSource>(
    () => PlanPreventivoRemoteDataSourceImpl(firestore: sl()),
  );
  sl.registerLazySingleton<PlanPreventivoRepository>(
    () => PlanPreventivoRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton(() => ObtenerPlanPreventivoUseCase(sl()));
  sl.registerLazySingleton(() => GuardarActividadPreventivaUseCase(sl()));
  sl.registerLazySingleton(() => DesactivarActividadPreventivaUseCase(sl()));
  sl.registerFactory(() => PlanPreventivoCubit(
        obtenerPlan: sl(),
        guardarActividad: sl(),
        desactivarActividad: sl(),
        obtenerInventario: sl(),
      ));

  // --- SECTORES Y VIÁTICOS (asistencia en sitio) ---
  sl.registerLazySingleton<SectoresAsistenciaRemoteDataSource>(
    () => SectoresAsistenciaRemoteDataSourceImpl(firestore: sl()),
  );
  sl.registerLazySingleton<SectoresAsistenciaRepository>(
    () => SectoresAsistenciaRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton(() => EscucharSectoresAsistenciaUseCase(sl()));
  sl.registerLazySingleton(() => EscucharTarifasAsistenciaUseCase(sl()));
  sl.registerLazySingleton(() => GuardarSectorAsistenciaUseCase(sl()));
  sl.registerLazySingleton(() => CambiarActivoSectorAsistenciaUseCase(sl()));
  sl.registerLazySingleton(() => GuardarTarifasAsistenciaUseCase(sl()));
  sl.registerFactory(() => SectoresAsistenciaCubit(
        escucharSectores: sl(),
        escucharTarifas: sl(),
        guardarSectorUseCase: sl(),
        cambiarActivoUseCase: sl(),
        guardarTarifasUseCase: sl(),
      ));
  sl.registerFactoryParam<AsistenciaSitioEvaluacionCubit, String, void>(
    (equipo, _) => AsistenciaSitioEvaluacionCubit(
      escucharSectores: sl(),
      escucharTarifas: sl(),
      equipo: equipo,
      guardarSector: sl(),
    ),
  );

  // --- INVENTARIO ---
  sl.registerLazySingleton<InventarioRemoteDataSource>(
    () => InventarioRemoteDataSourceImpl(firestore: sl()),
  );
  sl.registerLazySingleton<InventarioRepository>(
    () => InventarioRepositoryImpl(remoteDataSource: sl()),
  );

  // ===========================================================================
  // 4. CAPA DE DOMINIO (UseCases)
  // ===========================================================================
  
  // --- TICKETS ---
  sl.registerLazySingleton(() => ObtenerClientesUseCase(sl()));
  sl.registerLazySingleton(() => CrearTicketUseCase(sl()));
  sl.registerLazySingleton(() => ActualizarTicketUseCase(sl()));
  sl.registerLazySingleton(() => NotificarYGenerarActaUseCase(sl()));
  sl.registerLazySingleton(() => ObtenerTicketsUseCase(sl()));
  sl.registerLazySingleton(() => EscucharTicketsUseCase(sl()));
  sl.registerLazySingleton(() => SolicitarActaServidorUseCase(sl()));
  sl.registerLazySingleton(() => SolicitarInformeServidorUseCase(sl()));
  sl.registerLazySingleton(() => ObtenerTicketPorIdUseCase(sl())); 
  sl.registerLazySingleton(() => SubirEvidenciaUseCase(sl()));
  sl.registerLazySingleton(() => SubirActaPdfUseCase(sl())); 
  sl.registerLazySingleton(() => GenerarActaPdfUseCase(sl()));

  // --- AUTH ---
  sl.registerLazySingleton(() => IniciarSesionUseCase(sl()));
  sl.registerLazySingleton(() => CerrarSesionUseCase(sl()));
  sl.registerLazySingleton(() => RegistrarUsuarioUseCase(sl()));
  
  // --- CLIENTES ---
  sl.registerLazySingleton(() => RegistrarClienteUseCase(sl()));
  sl.registerLazySingleton(() => ObtenerTodosClientesUseCase(sl()));
  sl.registerLazySingleton(() => ActualizarClienteUseCase(sl()));
  sl.registerLazySingleton(() => SubirDocumentoEvaluacionUseCase(sl()));

  sl.registerLazySingleton(() => SubirDocumentoComercialUseCase(sl()));

  sl.registerLazySingleton(() => SubirOrdenVentaUseCase(sl()));
sl.registerLazySingleton(() => SubirOrdenCompraUseCase(sl()));
  sl.registerLazySingleton(() => FinalizarEvaluacionVentaRepuestoUseCase(sl()));
  sl.registerLazySingleton(() => RegistrarCotizacionComprasVentaUseCase(sl()));
  sl.registerLazySingleton(() => GuardarRepuestosVentaComercialUseCase(sl()));
  sl.registerLazySingleton(() => ConfirmarAceptacionClienteVentaUseCase(sl()));
  sl.registerLazySingleton(() => RegistrarCodigosCreadosUseCase(sl()));
  sl.registerLazySingleton(() => CerrarEntregaVentaUseCase(sl()));
  sl.registerLazySingleton(() => SubirCheckLiberacionUseCase(sl()));
  sl.registerLazySingleton(() => SincronizarReservaStockUseCase(sl()));
  sl.registerLazySingleton(() => CambiosDespachoUseCase(sl()));
  sl.registerLazySingleton(() => CambiosTallerUseCase(sl()));
  sl.registerLazySingleton(() => CrearMantenimientoInternoUseCase(sl()));
  sl.registerLazySingleton(() => ObtenerCatalogoActivosMantenimientoUseCase(sl()));
  sl.registerLazySingleton(() => GuardarBorradorUseCase(sl()));
  sl.registerLazySingleton(() => ObtenerBorradorUseCase(sl()));
  sl.registerLazySingleton(() => EliminarBorradorUseCase(sl()));
  sl.registerLazySingleton(() => AdjuntarEvidenciasMantenimientoUseCase(sl()));
  sl.registerLazySingleton(() => SubirArchivoAdjuntoUseCase(sl()));
  sl.registerLazySingleton(() => GuardarEvaluacionMantenimientoUseCase(sl()));
  sl.registerLazySingleton(() => RegistrarCodigosMantenimientoUseCase(sl()));
sl.registerLazySingleton(() => EscucharEstadoExcelUseCase(sl()));

  // ===========================================================================
  // 5. CAPA DE PRESENTACIÓN (Blocs)
  // ===========================================================================
  sl.registerFactory(() => MantenimientoInternoCubit(
        crearMantenimiento: sl(),
        subirEvidencia: sl(),
        adjuntarEvidencias: sl(),
        obtenerCatalogo: sl(),
        guardarBorrador: sl(),
        obtenerBorrador: sl(),
        eliminarBorrador: sl(),
      ));
  sl.registerFactory(() => EvaluacionMantenimientoCubit(
        obtenerActividades: sl(),
        obtenerInventario: sl(),
        subirArchivo: sl(),
        guardarEvaluacion: sl(),
        obtenerPlanPreventivo: sl(),
        guardarBorrador: sl(),
        obtenerBorrador: sl(),
        eliminarBorrador: sl(),
        darDeBajaComponente: sl(),
        anularRequerimiento: sl(),
      ));
  sl.registerFactory(() => CreacionCodigosMantenimientoCubit(registrar: sl()));
  sl.registerFactory(() => TicketBloc(
        obtenerClientes: sl(),
        crearTicket: sl(),
        actualizarTicket: sl(),
        notificarYGenerarActa: sl(),
        obtenerTickets: sl(),
        escucharTickets: sl(),
        subirEvidenciaUseCase: sl(),
        subirActaPdfUseCase: sl(), 
        generarActaPdfUseCase: sl(), 
        notificarYGenerarActaUseCase: sl(),
        subirDocumentoEvaluacionUseCase: sl(),
        subirDocumentoComercialUseCase: sl(),
        subirOrdenVentaUseCase: sl(), 
        subirOrdenCompraUseCase: sl(),
        finalizarEvaluacionVentaRepuesto: sl(),
        registrarCotizacionComprasVenta: sl(),
        guardarRepuestosVentaComercial: sl(),
        confirmarAceptacionClienteVenta: sl(),
        registrarCodigosCreados: sl(),
        cerrarEntregaVenta: sl(),
        subirCheckLiberacion: sl(),
        sincronizarReservaStock: sl(),
        cambiosDespacho: sl(),
        cambiosTaller: sl(),
        ticketRepository: sl(),
        
      ));

  sl.registerFactory(() => AuthBloc(
        iniciarSesion: sl(),
        cerrarSesion: sl(),
        registrarUsuarioUseCase: sl(),
        verificarSesionUseCase: sl(),
      ));
      
  // --- CLIENTES ---
  sl.registerFactory(() => ClienteBloc(
        registrarClienteUseCase: sl(),
        obtenerTodosClientesUseCase: sl(),
        actualizarClienteUseCase: sl(),
      ));

  // --- CATALOGO ---
  sl.registerLazySingleton(() => ObtenerActividadesPorEquipoUseCase(sl()));
  sl.registerLazySingleton(() => GuardarActividadCatalogoUseCase(sl()));
  sl.registerLazySingleton(() => EliminarActividadCatalogoUseCase(sl()));
  sl.registerLazySingleton(() => CargarCatalogoInicialUseCase(sl()));

  sl.registerFactory(() => CatalogoBloc(
        obtenerActividadesPorEquipo: sl(),
        guardarActividadCatalogo: sl(),
        eliminarActividadCatalogo: sl(),
        cargarCatalogoInicial: sl(),
      ));

  // --- INVENTARIO ---
  sl.registerLazySingleton(() => CargarStockDesdeExcelUseCase(sl()));
  sl.registerLazySingleton(() => ObtenerStockInventarioUseCase(sl()));
  sl.registerLazySingleton(() => ConsultarStockItemsUseCase(sl()));
  sl.registerLazySingleton(() => EscucharStockInventarioUseCase(sl()));
  // Generación de solicitud de materiales (sin ticket; solo lee el inventario).
  sl.registerFactory(() => SolicitudMaterialesCubit(escucharStock: sl()));
  // Reparto del stock apartado por orden de llegada (tickets activos en vivo).
  sl.registerLazySingleton(() => EscucharReservasActivasUseCase(sl()));
  sl.registerFactoryParam<SubidaTrabajoCubit, String, void>(
    (ticketId, _) => SubidaTrabajoCubit(ticketId: ticketId, subirArchivo: sl()),
  );
  sl.registerFactory(() => ReservasStockCubit(escucharReservasActivas: sl()));

  sl.registerFactory(() => InventarioBloc(
        cargarStockDesdeExcel: sl(),
        obtenerStockInventario: sl(),
        consultarStockItems: sl(),
        escucharStockInventario: sl(),
      ));

  // --- REPORTES ---
  sl.registerLazySingleton<FacturacionRemoteDataSource>(
    () => FacturacionRemoteDataSourceImpl(firestore: sl()),
  );
  sl.registerLazySingleton<FacturacionRepository>(
    () => FacturacionRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton(() => ObtenerFacturacionUseCase(sl()));
  sl.registerFactory(() => ReporteSemanalCubit(
        obtenerTickets: sl(),
        obtenerClientes: sl(),
        obtenerFacturacion: sl(),
      ));

  // --- Maquinaria: salida/retorno de máquinas ---
  sl.registerLazySingleton<MaquinariaRemoteDataSource>(
    () => MaquinariaRemoteDataSourceImpl(firestore: sl(), storage: sl()),
  );
  sl.registerLazySingleton<IMaquinariaRepository>(
    () => MaquinariaRepositoryImpl(dataSource: sl(), catalogoActivos: sl()),
  );
  sl.registerLazySingleton(() => ObtenerConfiguracionMaquinariaUseCase(sl()));
  sl.registerLazySingleton(() => ObtenerPersonalPorRolUseCase(sl()));
  sl.registerLazySingleton(() => ObtenerUltimoHorometroUseCase(sl()));
  sl.registerLazySingleton(() => RegistrarMovimientoUseCase(sl()));
  sl.registerLazySingleton(() => ListarRecepcionesPendientesUseCase(sl()));
  sl.registerLazySingleton(() => ConfirmarRecepcionUseCase(sl()));
  sl.registerLazySingleton(() => ListarActivosEnCamaroneraUseCase(sl()));
  sl.registerLazySingleton(() => ObtenerSalidasReferenciaUseCase(sl()));
  sl.registerLazySingleton(() => ListarEstadosActivosUseCase(sl()));
  sl.registerLazySingleton(() => GuardarEstadoActivoUseCase(sl()));
  sl.registerLazySingleton(() => CambiarDisponibilidadActivoUseCase(sl()));
  sl.registerLazySingleton(() => ListarDiscrepanciasPendientesUseCase(sl()));
  sl.registerLazySingleton(() => ListarAccesoriosFaltantesUseCase(sl()));
  sl.registerLazySingleton(() => MarcarAccesoriosRevisadosUseCase(sl()));
  sl.registerLazySingleton(() => AnularOtDiscrepanciaUseCase(sl()));
  sl.registerLazySingleton(() => ResolverDiscrepanciaUseCase(maquinaria: sl(), anularOt: sl()));
  sl.registerLazySingleton(() => ReportarDiscrepanciaUseCase(
        maquinaria: sl(),
        crear: sl(),
        adjuntar: sl(),
        catalogo: sl(),
        anularOt: sl(),
      ));
  // Estado, historial y reporte de maquinaria.
  sl.registerLazySingleton(() => ListarMovimientosActivoUseCase(sl()));
  sl.registerLazySingleton(() => ListarMovimientosEntreUseCase(sl()));
  // Requerimiento (OT) desde los hallazgos de una inspección.
  sl.registerLazySingleton(() => PrepararRequerimientosUseCase(sl()));
  sl.registerLazySingleton(() => GenerarRequerimientoUseCase(
        tickets: sl(),
        maquinaria: sl(),
        crear: sl(),
        adjuntar: sl(),
        catalogo: sl(),
      ));
  sl.registerLazySingleton(() => DarDeBajaComponenteUseCase(sl()));
  sl.registerLazySingleton(() => AnularRequerimientoInspeccionUseCase(sl()));
}
