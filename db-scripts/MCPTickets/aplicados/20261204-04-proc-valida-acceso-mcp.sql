-- Change: apc-mcp-tickets-acceso-por-perfil | Task: 2.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-04
-- Change: apc-mcp-tickets-acceso-por-perfil | Base: DESARROLLO | Origen: workspace/provisorio-acceso-clientes-mcp.sql (aplicado en crear-prod el 2026-11-21)
-- Seccion 3. Objeto nuevo en DESARROLLO. Inverso: DROP PROCEDURE PROC_VALIDA_ACCESO_MCP; (despues de quitar sus usos)

/* ============================================================================
   3. PROC_VALIDA_ACCESO_MCP
   Misma firma (la usan 9 SPs). Se quita el INSERT de diagnostico en LOG_ERRORES_WEB:
   corria en cada llamada (tambien desde JK3/portal) con transaccion autonoma.
   ========================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_VALIDA_ACCESO_MCP (
  P_TIPO VARCHAR(20),
  P_COD_DESARROLLADOR INTEGER,
  P_COD_ASIGNACION_JK3 INTEGER
)
AS
/*
  Nombre: PROC_VALIDA_ACCESO_MCP
  Descripcion: PROVISORIO. Barrera para usuarios externos que llegan por el MCP Tickets
               (perfiles 1 y 2, ver FN_MCP_PERFIL). Perfil 0 o sin sesion MCP: sale sin
               hacer nada. Sin acceso: lanza EXC_MCP_SIN_ACCESO.
                 TICKETS            bloqueo total para externos (SP de tickets sin validacion
                                    por ticket; no deberia quedar ninguno)
                 TAREAS             perfil 2 bloqueado (crear tarea)
                 AGENDAS            perfil 2 bloqueado
                 PRESUPUESTOS       perfil 2 bloqueado
                 TAREAS_RESPONSABLE bloqueo total para externos
                 DESARROLLADOR      P_COD_DESARROLLADOR propio o companero
                 TAREA              P_COD_ASIGNACION_JK3 propia (editar, mover)
                 TAREA_COMPANERO    P_COD_ASIGNACION_JK3 propia o de companero (leer, comentar)
               Para tickets y clientes puntuales usar FN_MCP_ACCESO_TICKET / FN_MCP_ACCESO_CLIENTE.
  Ultima modificacion: 2026-11-21
*/
DECLARE VARIABLE V_PERFIL SMALLINT;
BEGIN
  V_PERFIL = FN_MCP_PERFIL();
  IF (V_PERFIL = 0) THEN
    EXIT;

  IF (P_TIPO = 'TICKETS') THEN
    EXCEPTION EXC_MCP_SIN_ACCESO 'Tu usuario no tiene acceso a esta funcion de tickets.';
  ELSE IF (P_TIPO = 'TAREAS') THEN
  BEGIN
    IF (V_PERFIL = 2) THEN
      EXCEPTION EXC_MCP_SIN_ACCESO 'Tu usuario no tiene acceso a las tareas.';
  END
  ELSE IF (P_TIPO = 'AGENDAS') THEN
  BEGIN
    IF (V_PERFIL = 2) THEN
      EXCEPTION EXC_MCP_SIN_ACCESO 'Tu usuario no tiene acceso a las agendas.';
  END
  ELSE IF (P_TIPO = 'PRESUPUESTOS') THEN
  BEGIN
    IF (V_PERFIL = 2) THEN
      EXCEPTION EXC_MCP_SIN_ACCESO 'Tu usuario no tiene acceso a los presupuestos.';
  END
  ELSE IF (P_TIPO = 'TAREAS_RESPONSABLE') THEN
    EXCEPTION EXC_MCP_SIN_ACCESO 'Tu usuario no puede consultar tareas por responsable (usa listar_tareas_desarrollador).';
  ELSE IF (P_TIPO = 'DESARROLLADOR') THEN
  BEGIN
    IF (FN_MCP_ACCESO_DESARROLLADOR(:P_COD_DESARROLLADOR) = 0) THEN
      EXCEPTION EXC_MCP_SIN_ACCESO 'Solo podes consultar tus tareas o las de tus companeros.';
  END
  ELSE IF (P_TIPO = 'TAREA') THEN
  BEGIN
    IF (FN_MCP_ACCESO_TAREA(:P_COD_ASIGNACION_JK3, 1) = 0) THEN
      EXCEPTION EXC_MCP_SIN_ACCESO 'La tarea ' || COALESCE(P_COD_ASIGNACION_JK3, 0) || ' no esta asignada a tu usuario.';
  END
  ELSE IF (P_TIPO = 'TAREA_COMPANERO') THEN
  BEGIN
    IF (FN_MCP_ACCESO_TAREA(:P_COD_ASIGNACION_JK3, 0) = 0) THEN
      EXCEPTION EXC_MCP_SIN_ACCESO 'La tarea ' || COALESCE(P_COD_ASIGNACION_JK3, 0) || ' no es tuya ni de un companero.';
  END
  ELSE
    EXCEPTION EXC_MCP_SIN_ACCESO 'PROC_VALIDA_ACCESO_MCP: tipo de validacion desconocido (' || COALESCE(P_TIPO, 'NULL') || ').';
END^

SET TERM ; ^

COMMIT;
