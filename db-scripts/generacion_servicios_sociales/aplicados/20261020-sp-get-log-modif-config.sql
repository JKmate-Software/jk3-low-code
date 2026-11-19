-- Change: dm-ticket-69158-causa-nro-pedido-modif-config | Task: 9.4 | Server: manual | Aplicado: 2026-10-20
-- Change OpenSpec: dm-ticket-69158-causa-nro-pedido-modif-config (ticket JKmate #69158) | Task: 9.4
-- Cambio pedido por el cliente (2026-10-20): la grilla GRILLA_MODIF_AFI de Consulta Mostrador
-- (1000010134) pasa a Contactos › Titular actual y muestra todas las modificaciones de la
-- afiliación, sin rango de fechas (salen P_FECHA_DESDE y P_FECHA_HASTA). CAUSA sale ahora de
-- CAT_MENSAJE.CATEGORIA; se mantiene el nombre de salida para no tocar la columna de la grilla.
-- Lo consume solo 1000010134 vía el webservice homónimo (parámetros a actualizar en la task 9.6).
-- Requiere 04-alter-log-modif-configs-agregar-cat-mensaje.sql.
-- Respaldo: rollback/20261020-04-07-log-modif-configs-cat-mensaje-rollback.sql.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_LOG_MODIF_CONFIG (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    FECHA_HORA TIMESTAMP,
    COD_USUARIO INTEGER,
    USUARIO VARCHAR(50),
    COD_CATEGORIA_MENSAJE INTEGER,
    CAUSA VARCHAR(50),
    NRO_PEDIDO VARCHAR(20)
)
AS
/*
  Nombre: PROC_GET_LOG_MODIF_CONFIG
  Descripción: Todas las modificaciones registradas en LOG_MODIF_CONFIGS para la afiliación
    P_COD_CONFIGURACION, de la más reciente a la más antigua, con el nombre del usuario y la
    descripción de la causa (CAT_MENSAJE.CATEGORIA). Consulta de grilla: sin RESULTADO/MENSAJE_ERROR.
  Última modificación: 2026-10-20
*/
BEGIN
  FOR
    SELECT L.FECHA_HORA, L.COD_USUARIO, U.NOMBRE, L.COD_CATEGORIA_MENSAJE, M.CATEGORIA, L.NRO_PEDIDO
    FROM LOG_MODIF_CONFIGS L
    LEFT JOIN USUARIOS U ON U.COD_USUARIO = L.COD_USUARIO
    LEFT JOIN CAT_MENSAJE M ON M.COD_CATEGORIA_MENSAJE = L.COD_CATEGORIA_MENSAJE
    WHERE L.COD_CONFIGURACION = :P_COD_CONFIGURACION
    ORDER BY L.FECHA_HORA DESC
    INTO :FECHA_HORA, :COD_USUARIO, :USUARIO, :COD_CATEGORIA_MENSAJE, :CAUSA, :NRO_PEDIDO
  DO
    SUSPEND;
END^

SET TERM ; ^
