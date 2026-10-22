-- Change: flc-ocultar-eventos-internos-vista-cliente
-- Excluye del resultado los eventos marcados como internos (EVENTOS.INTERNO = 1). Un evento
-- interno existe justamente para que el cliente no se entere de el (no se le notifica via
-- MENSAJES_CLIENTES/DET_RECLAMOS_CLIENTES), pero PROC_GET_EVTOS_X_USU_CLIENTE lo pintaba igual
-- en el calendario de la vista de cliente. Mismos parametros de entrada y columnas de salida.

CREATE OR ALTER PROCEDURE PROC_GET_EVTOS_X_USU_CLIENTE
/*
Nombre: PROC_GET_EVTOS_X_USU_CLIENTE
Descripcion: Lista los eventos (mismas columnas que PROC_GET_EVTOS_X_USUARIO) de los tickets donde
  el usuario logueado es cliente (via CLIENTES_USUARIOS -> RECLAMOS.COD_CLIENTE ->
  EVENTOS.COD_RECLAMO), en el rango de fechas dado, excluyendo los eventos marcados como internos
  (EVENTOS.INTERNO = 1). Uso exclusivo de abm/agendaEventoTickets (vista cliente, solo lectura).
Ultima modificacion: 2026-09-25
*/
(
    P_COD_USUARIO INTEGER,
    FECHA_DESDE DATE,
    FECHA_HASTA DATE
)
RETURNS (
    COD_AGENDA INTEGER,
    AGENDA VARCHAR(50),
    COD_EVENTO INTEGER,
    NOMBRE_EVENTO VARCHAR(70),
    COD_SERVICIO_SEPELIO INTEGER,
    FECHA_HORA_INICIO TIMESTAMP,
    FECHA_HORA_FIN TIMESTAMP,
    COLOR VARCHAR(8)
)
AS
BEGIN
  FOR
    SELECT DISTINCT EV.COD_EVENTO, EV.EVENTO, EV.FECHA_EVENTO, EV.FECHA_HASTA,
           EV.COD_SERVICIO_SEPELIO, EV.COD_AGENDA, A.NOMBRE, A.COLORWEB
    FROM EVENTOS EV
    JOIN AGENDA_EVENTOS A ON A.COD_AGENDA_EVENTO = EV.COD_AGENDA
    JOIN RECLAMOS R ON R.COD_RECLAMO = EV.COD_RECLAMO
    JOIN CLIENTES_USUARIOS CU ON CU.COD_CLIENTE = R.COD_CLIENTE
    WHERE CU.COD_USUARIO = :P_COD_USUARIO
      AND CAST(EV.FECHA_EVENTO AS DATE) BETWEEN :FECHA_DESDE AND :FECHA_HASTA
      AND (EV.INTERNO = 0 OR EV.INTERNO IS NULL)
    ORDER BY EV.FECHA_EVENTO, EV.FECHA_HASTA
    INTO :COD_EVENTO, :NOMBRE_EVENTO, :FECHA_HORA_INICIO, :FECHA_HORA_FIN, :COD_SERVICIO_SEPELIO,
         :COD_AGENDA, :AGENDA, :COLOR
  DO
    SUSPEND;
END
