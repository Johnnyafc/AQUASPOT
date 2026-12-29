// lib/features/maquinaria/domain/services/checklist_maquinaria_catalogo.dart
//
// Catálogo fijo del checklist de maquinaria (blueprint 1a, sección 2): 94 ítems
// en 8 secciones, en el orden de las secciones y de los ítems del blueprint.
// Datos puros, sin Flutter ni Firebase.

import '../entities/capacidad_activo.dart';
import '../entities/definicion_item.dart';
import '../entities/seccion_checklist.dart';

class ChecklistMaquinariaCatalogo {
  static const List<DefinicionItem> items = [
    // Sistema hidráulico (9)
    DefinicionItem(
      id: 'hid_nivel_aceite',
      nombre: 'Nivel de aceite',
      seccion: SeccionChecklist.hidraulico,
      obligatorio: true,
    ),
    DefinicionItem(
      id: 'hid_estado_aceite',
      nombre: 'Estado del aceite',
      seccion: SeccionChecklist.hidraulico,
      obligatorio: true,
    ),
    DefinicionItem(
      id: 'hid_valvula_paso',
      nombre: 'Válvula de paso hidráulica',
      seccion: SeccionChecklist.hidraulico,
    ),
    DefinicionItem(
      id: 'hid_valvula_alivio',
      nombre: 'Válvula de alivio',
      seccion: SeccionChecklist.hidraulico,
    ),
    DefinicionItem(
      id: 'hid_manometro',
      nombre: 'Manómetro',
      seccion: SeccionChecklist.hidraulico,
    ),
    DefinicionItem(
      id: 'hid_mando',
      nombre: 'Mando hidráulico',
      seccion: SeccionChecklist.hidraulico,
    ),
    DefinicionItem(
      id: 'hid_acoples_rapidos',
      nombre: 'Estado de acoples rápidos',
      seccion: SeccionChecklist.hidraulico,
    ),
    DefinicionItem(
      id: 'hid_mangueras_maquina',
      nombre: 'Mangueras hidráulicas de la máquina',
      seccion: SeccionChecklist.hidraulico,
    ),
    DefinicionItem(
      id: 'hid_fugas_aceite',
      nombre: 'Fugas de aceite',
      seccion: SeccionChecklist.hidraulico,
    ),

    // Sistema eléctrico (13)
    DefinicionItem(
      id: 'ele_encendido_comap',
      nombre: 'Encendido de COMAP',
      seccion: SeccionChecklist.electrico,
    ),
    DefinicionItem(
      id: 'ele_luces',
      nombre: 'Luces',
      seccion: SeccionChecklist.electrico,
      obligatorio: true,
    ),
    DefinicionItem(
      id: 'ele_sensor_temperatura',
      nombre: 'Sensor de temperatura',
      seccion: SeccionChecklist.electrico,
    ),
    DefinicionItem(
      id: 'ele_secuencia_bascula',
      nombre: 'Secuencia de prueba de la báscula',
      seccion: SeccionChecklist.electrico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'ele_sensor_presion',
      nombre: 'Sensor de presión',
      seccion: SeccionChecklist.electrico,
    ),
    DefinicionItem(
      id: 'ele_calibracion',
      nombre: 'Prueba de calibración',
      seccion: SeccionChecklist.electrico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'ele_baliza',
      nombre: 'Prueba de baliza (licuadora)',
      seccion: SeccionChecklist.electrico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'ele_limpieza_hmi',
      nombre: 'Limpieza de tablero de pantalla HMI',
      seccion: SeccionChecklist.electrico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'ele_limpieza_principal',
      nombre: 'Limpieza de tablero principal',
      seccion: SeccionChecklist.electrico,
    ),
    DefinicionItem(
      id: 'ele_alarmas_hmi',
      nombre: 'Revisión de alarmas de HMI',
      seccion: SeccionChecklist.electrico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'ele_cableado',
      nombre: 'Revisión visual de cableado',
      seccion: SeccionChecklist.electrico,
    ),
    DefinicionItem(
      id: 'ele_celdas_carga',
      nombre: 'Revisión visual de celdas de carga',
      seccion: SeccionChecklist.electrico,
      requiere: CapacidadActivo.bascula,
    ),

    // Motor diésel (11)
    DefinicionItem(
      id: 'mot_nivel_combustible',
      nombre: 'Nivel de combustible',
      seccion: SeccionChecklist.motorDiesel,
      obligatorio: true,
    ),
    DefinicionItem(
      id: 'mot_aceite_motor',
      nombre: 'Nivel de aceite de motor',
      seccion: SeccionChecklist.motorDiesel,
    ),
    DefinicionItem(
      id: 'mot_estado_aceite_motor',
      nombre: 'Estado de aceite de motor',
      seccion: SeccionChecklist.motorDiesel,
    ),
    DefinicionItem(
      id: 'mot_refrigerante',
      nombre: 'Nivel de refrigerante',
      seccion: SeccionChecklist.motorDiesel,
    ),
    DefinicionItem(
      id: 'mot_estado_refrigerante',
      nombre: 'Estado de refrigerante',
      seccion: SeccionChecklist.motorDiesel,
    ),
    DefinicionItem(
      id: 'mot_banda',
      nombre: 'Tensión/estado de banda de motor',
      seccion: SeccionChecklist.motorDiesel,
    ),
    DefinicionItem(
      id: 'mot_purga_filtro',
      nombre: 'Purga de filtro separador de agua',
      seccion: SeccionChecklist.motorDiesel,
    ),
    DefinicionItem(
      id: 'mot_panal_radiador',
      nombre: 'Limpieza de panal de radiador',
      seccion: SeccionChecklist.motorDiesel,
    ),
    DefinicionItem(
      id: 'mot_bornes_bateria',
      nombre: 'Bornes de batería',
      seccion: SeccionChecklist.motorDiesel,
    ),
    DefinicionItem(
      id: 'mot_valvula_combustible',
      nombre: 'Válvula de paso de combustible',
      seccion: SeccionChecklist.motorDiesel,
    ),
    DefinicionItem(
      id: 'mot_chicote',
      nombre: 'Chicote',
      seccion: SeccionChecklist.motorDiesel,
    ),

    // Sistema mecánico (15)
    DefinicionItem(
      id: 'mec_eje_motriz',
      nombre: 'Eje motriz',
      seccion: SeccionChecklist.mecanico,
    ),
    DefinicionItem(
      id: 'mec_llantas',
      nombre: 'Llantas',
      seccion: SeccionChecklist.mecanico,
    ),
    DefinicionItem(
      id: 'mec_fisuras_chasis',
      nombre: 'Fisuras en chasis',
      seccion: SeccionChecklist.mecanico,
    ),
    DefinicionItem(
      id: 'mec_fisuras_tolva',
      nombre: 'Fisuras en tolva',
      seccion: SeccionChecklist.mecanico,
    ),
    DefinicionItem(
      id: 'mec_parrilla_tolva',
      nombre: 'Parrilla de tolva',
      seccion: SeccionChecklist.mecanico,
    ),
    DefinicionItem(
      id: 'mec_camisa_jalon',
      nombre: 'Camisa de jalón',
      seccion: SeccionChecklist.mecanico,
    ),
    DefinicionItem(
      id: 'mec_jalon',
      nombre: 'Jalón',
      seccion: SeccionChecklist.mecanico,
    ),
    DefinicionItem(
      id: 'mec_bloqueo_bascula',
      nombre: 'Bloqueo/desbloqueo de báscula',
      seccion: SeccionChecklist.mecanico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'mec_compuerta_vertical',
      nombre: 'Movimiento de compuerta vertical',
      seccion: SeccionChecklist.mecanico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'mec_tambor',
      nombre: 'Movimiento de tambor / compuerta de pesaje',
      seccion: SeccionChecklist.mecanico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'mec_amort_compuerta',
      nombre: 'Amortiguadores de compuerta vertical',
      seccion: SeccionChecklist.mecanico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'mec_patas',
      nombre: 'Patas mecánicas',
      seccion: SeccionChecklist.mecanico,
      obligatorio: true,
    ),
    DefinicionItem(
      id: 'mec_amort_tambor',
      nombre: 'Amortiguadores de tambor',
      seccion: SeccionChecklist.mecanico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'mec_banda_compresor',
      nombre: 'Banda del compresor',
      seccion: SeccionChecklist.mecanico,
      requiere: CapacidadActivo.bascula,
    ),
    DefinicionItem(
      id: 'mec_cadenas_celda',
      nombre: 'Cadenas de celda',
      seccion: SeccionChecklist.mecanico,
      requiere: CapacidadActivo.bascula,
    ),

    // Sistema neumático (6): todos requieren la capacidad neumático
    DefinicionItem(
      id: 'neu_carga_tanque',
      nombre: 'Carga del tanque de aire a 110-120 PSI',
      seccion: SeccionChecklist.neumatico,
      obligatorio: true,
      requiere: CapacidadActivo.neumatico,
    ),
    DefinicionItem(
      id: 'neu_unidad_mantenimiento',
      nombre: 'Revisión de unidad de mantenimiento',
      seccion: SeccionChecklist.neumatico,
      requiere: CapacidadActivo.neumatico,
    ),
    DefinicionItem(
      id: 'neu_purga_unidad',
      nombre: 'Purga de unidad de mantenimiento',
      seccion: SeccionChecklist.neumatico,
      requiere: CapacidadActivo.neumatico,
    ),
    DefinicionItem(
      id: 'neu_aceite_unidad',
      nombre: 'Revisión de aceite de unidad de mantenimiento',
      seccion: SeccionChecklist.neumatico,
      requiere: CapacidadActivo.neumatico,
    ),
    DefinicionItem(
      id: 'neu_mangueras',
      nombre: 'Estado general de las mangueras neumáticas',
      seccion: SeccionChecklist.neumatico,
      requiere: CapacidadActivo.neumatico,
    ),
    DefinicionItem(
      id: 'neu_purga_tanque',
      nombre: 'Purga del tanque de aire',
      seccion: SeccionChecklist.neumatico,
      requiere: CapacidadActivo.neumatico,
    ),

    // Caracol y chute (20)
    DefinicionItem(
      id: 'car_carcasa',
      nombre: 'Carcasa',
      seccion: SeccionChecklist.caracolYChute,
      obligatorio: true,
    ),
    DefinicionItem(
      id: 'car_cople_macho',
      nombre: 'Cople soldable macho 8"',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_cople_brida',
      nombre: 'Cople brida hembra 10"',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_chasis',
      nombre: 'Chasis',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_serpentin',
      nombre: 'Serpentín',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_bases_serpentin',
      nombre: 'Bases del serpentín',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_manguera_interna',
      nombre: 'Manguera interna',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_mangueras_15m',
      nombre: 'Mangueras de 15 m',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_acoples_rapidos',
      nombre: 'Acoples rápidos',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_impulsor',
      nombre: 'Impulsor',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_motor_hidraulico',
      nombre: 'Motor hidráulico',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_chute',
      nombre: 'Chute',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_marco_chute',
      nombre: 'Marco de chute',
      seccion: SeccionChecklist.caracolYChute,
    ),
    // Ítems agregados el 03/12/2026 (revisión de entrega del caracol).
    DefinicionItem(
      id: 'car_equipo_limpio',
      nombre: 'Equipo lavado y limpio (aceite, virutas, polvo, etc.)',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_tapa_delantera',
      nombre: 'Tapa delantera (ajuste de pernería, sin rebabas de silicona)',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_tapa_trasera',
      nombre: 'Tapa trasera (ajuste de pernería, sin rebabas de silicona)',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_tapon_aluminio',
      nombre: 'Tapón de aluminio (sin filos, sin rebabas)',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_acople_rapido_adicional',
      nombre: 'Acople rápido adicional entregado (si aplica)',
      seccion: SeccionChecklist.caracolYChute,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'car_giro_antihorario',
      nombre: 'Dirección de giro antihorario',
      seccion: SeccionChecklist.caracolYChute,
    ),
    DefinicionItem(
      id: 'car_prueba_presion',
      nombre: 'Prueba de presión de 2000 PSI',
      seccion: SeccionChecklist.caracolYChute,
    ),

    // Accesorios (13): todos con cantidad y obligatorios; si no lleva, se marca "No lleva"
    DefinicionItem(
      id: 'acc_extensiones_hidraulicas',
      nombre: 'Extensiones hidráulicas',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_abrazadera_10',
      nombre: 'Abrazadera de enganche de 10"',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_abrazadera_8',
      nombre: 'Abrazadera de enganche de 8"',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_ligas_empaque',
      nombre: 'Ligas de empaque',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_codo_90',
      nombre: 'Codo de 90°',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_codo_65',
      nombre: 'Codo de 65°',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_mangueras_anilladas',
      nombre: 'Mangueras anilladas hembra/macho',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_manguera_desague_anillada',
      nombre: 'Manguera anillada de desagüe',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_manguera_desague_flexible',
      nombre: 'Manguera flexible de desagüe',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_manguera_descarga',
      nombre: 'Manguera de descarga de camarón',
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_manguera_6',
      nombre: "Manguera de 6' - 5 m",
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_manguera_8',
      nombre: "Manguera de 8' - 5 m",
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),
    DefinicionItem(
      id: 'acc_tubo_pvc_8',
      nombre: "Tubo de PVC de 8' - 5 m",
      seccion: SeccionChecklist.accesorios,
      conCantidad: true,
      permiteNoLleva: true,
    ),

    // Contador de camarón (10)
    DefinicionItem(
      id: 'con_estructura',
      nombre: 'Estructura',
      seccion: SeccionChecklist.contador,
    ),
    DefinicionItem(
      id: 'con_ruedas',
      nombre: 'Ruedas',
      seccion: SeccionChecklist.contador,
    ),
    DefinicionItem(
      id: 'con_semaforo',
      nombre: 'Semáforo',
      seccion: SeccionChecklist.contador,
    ),
    DefinicionItem(
      id: 'con_espejo',
      nombre: 'Espejo',
      seccion: SeccionChecklist.contador,
    ),
    DefinicionItem(
      id: 'con_computador',
      nombre: 'Computador',
      seccion: SeccionChecklist.contador,
    ),
    DefinicionItem(
      id: 'con_acoples_8',
      nombre: 'Acoples M/H de 8"',
      seccion: SeccionChecklist.contador,
    ),
    DefinicionItem(
      id: 'con_cables',
      nombre: 'Cables',
      seccion: SeccionChecklist.contador,
    ),
    DefinicionItem(
      id: 'con_calibracion',
      nombre: 'Calibración',
      seccion: SeccionChecklist.contador,
    ),
    DefinicionItem(
      id: 'con_lampara',
      nombre: 'Lámpara',
      seccion: SeccionChecklist.contador,
    ),
    DefinicionItem(
      id: 'con_prueba_encendido',
      nombre: 'Prueba de encendido',
      seccion: SeccionChecklist.contador,
      obligatorio: true,
    ),
  ];
}
