-- Change: dm-ticket-69158-causa-nro-pedido-modif-config | Task: 2.3 | Server: manual | Aplicado: 2026-10-19
-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158)
-- SP nuevo. Lo consume Consulta Mostrador de Servicios Sociales (1000010134), pestaña "Cambios en
-- la afiliación", grilla GRILLA_MODIF_AFI, vía el webservice homónimo, solo con PRJ_PLENITUD.
-- Requiere 01-tabla-log-modif-configs.sql. No modifica ningún SP existente.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_LOG_MODIF_CONFIG (
    P_COD_CONFIGURACION INTEGER,
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE
)
RETURNS (
    FECHA_HORA TIMESTAMP,
    COD_USUARIO INTEGER,
    USUARIO VARCHAR(50),
    CAUSA VARCHAR(200),
    NRO_PEDIDO VARCHAR(20)
)
AS
/*
  Nombre: PROC_GET_LOG_MODIF_CONFIG
  Descripción: Modificaciones registradas en LOG_MODIF_CONFIGS para la afiliación
    P_COD_CONFIGURACION entre P_FECHA_DESDE y P_FECHA_HASTA, ambos días inclusive, de la más
    reciente a la más antigua. Consulta de grilla: sin RESULTADO/MENSAJE_ERROR.
  Última modificación: 2026-10-16
*/
BEGIN
  FOR
    SELECT L.FECHA_HORA, L.COD_USUARIO, U.NOMBRE, L.CAUSA, L.NRO_PEDIDO
    FROM LOG_MODIF_CONFIGS L
    LEFT JOIN USUARIOS U ON U.COD_USUARIO = L.COD_USUARIO
    WHERE L.COD_CONFIGURACION = :P_COD_CONFIGURACION
      AND L.FECHA_HORA >= :P_FECHA_DESDE
      AND L.FECHA_HORA < DATEADD(1 DAY TO :P_FECHA_HASTA)
    ORDER BY L.FECHA_HORA DESC
    INTO :FECHA_HORA, :COD_USUARIO, :USUARIO, :CAUSA, :NRO_PEDIDO
  DO
    SUSPEND;
END^

SET TERM ; ^
