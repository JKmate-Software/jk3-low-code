-- Change OpenSpec: ba-notificaciones-titulo-breadcrumb-filtros
-- Alta de PROC_LIST_TIPO_NOTIF_TICKET: no existe hoy ningún webservice/SP de catálogo sobre
-- TIPO_NOTIF_TICKET (confirmado con listar_webservices filtro "TIPO_NOTIF" -- 0 resultados, ver
-- tasks.md 1.2). abm/notificaciones lo usa para armar los checks del panel de filtros con el
-- catálogo real (COD_TIPO_NOTIF/DESCRIPCION), en vez de hardcodear los 2 tipos ya mapeados en el JS.
--
-- Tabla fuente (DDL confirmado con extract_ddl):
--   CREATE TABLE TIPO_NOTIF_TICKET (
--     COD_TIPO_NOTIF SMALLINT NOT NULL,
--     DESCRIPCION VARCHAR(50) NOT NULL,
--     CONSTRAINT PK_TIPO_NOTIF_TICKET PRIMARY KEY (COD_TIPO_NOTIF)
--   )
-- Catálogo chico y de solo lectura para este change -- sin parámetros de entrada, contrato
-- RESULTADO/MENSAJE_ERROR estándar (firebird-conventions).

SET TERM ^ ;

/*
Nombre: PROC_LIST_TIPO_NOTIF_TICKET
Descripción: Lista el catálogo completo de TIPO_NOTIF_TICKET (COD_TIPO_NOTIF + DESCRIPCION), para
  armar los checks de tipo del panel de filtros de abm/notificaciones.
Última modificación: 2026-12-02 -- alta inicial (change ba-notificaciones-titulo-breadcrumb-filtros)
*/
CREATE OR ALTER PROCEDURE PROC_LIST_TIPO_NOTIF_TICKET
RETURNS (
    COD_TIPO_NOTIF SMALLINT,
    DESCRIPCION VARCHAR(50),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  FOR
    SELECT T.COD_TIPO_NOTIF, T.DESCRIPCION
    FROM TIPO_NOTIF_TICKET T
    ORDER BY T.COD_TIPO_NOTIF
    INTO :COD_TIPO_NOTIF, :DESCRIPCION
  DO
  BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    SUSPEND;
  END

  IF (:RESULTADO IS NULL) THEN
  BEGIN
    COD_TIPO_NOTIF = NULL;
    DESCRIPCION = NULL;
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    SUSPEND;
  END
END
^

SET TERM ; ^
