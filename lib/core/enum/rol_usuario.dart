enum RolUsuario { 
  requerimiento, 
  tecnico, 
  supervisor,
  recepcion,
  admin,
  comercial,
  costos, 
  compras,
  bodega,
  procesoTrabajo,
  logistica, // Maquinaria: solo lee el Estado de maquinaria (no cambia la disponibilidad)
  operador, // Maquinaria: recibe y retorna máquinas (usuarios que crea el admin)
  desconocido // Estado de fallo de seguridad
}