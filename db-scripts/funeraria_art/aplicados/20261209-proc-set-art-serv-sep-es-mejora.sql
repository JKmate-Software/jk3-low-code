-- Change: fl-tarea-7163-funeraria-art-guardar-es-mejora | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-09
-- Change: fl-tarea-7163-funeraria-art-guardar-es-mejora | Task: 1.2 | Tarea JKmate #7163
-- PROC_SET_ART_SERV_SEP (webservice Actualizar_Art_Ser_Sep, guardado de la modal de detalle de
-- abm/funeraria_art) no actualizaba SERVICIO_SEPELIO_ARTICULOS.ES_MEJORA, asi que el check
-- "Es mejora" (chkMej) no se guardaba.
-- Unico cambio sobre el procedure vigente (DDL extraido de DESARROLLO, resto del cuerpo igual):
-- parametro ES_MEJORA SMALLINT = NULL al final de la firma (las llamadas con los 9 parametros
-- anteriores siguen funcionando) y S.ES_MEJORA = COALESCE(:ES_MEJORA, S.ES_MEJORA) en el UPDATE
-- (si no llega, no se modifica). Se respeta la salida legada RESULTADO = ROW_COUNT.
-- Rollback: db-scripts/funeraria_art/rollback/proc-set-art-serv-sep-es-mejora-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_ART_SERV_SEP (
    COD_SERVICIO_SEPELIO INTEGER,
    ORDEN INTEGER,
    COD_ARTICULO VARCHAR(50),
    CANTIDAD NUMERIC(18, 3),
    MONTO NUMERIC(18, 3),
    DESCUENTO NUMERIC(18, 3),
    COD_VENDEDOR INTEGER,
    FECHA_SOLICITUD_PARQUE DATE,
    HORA_SOLICITUD_PARQUE INTEGER,
    ES_MEJORA SMALLINT = NULL
)
RETURNS (
    RESULTADO INTEGER
)
AS
/*
  Nombre: PROC_SET_ART_SERV_SEP
  Descripcion: Actualiza un articulo ya cargado en un servicio de sepelio desde la modal de detalle
               de abm/funeraria_art (monto, descuento, cantidad, vendedor, fecha y hora de solicitud
               al parque y marca de mejora). ES_MEJORA es opcional: si llega NULL se conserva el
               valor actual. Devuelve RESULTADO = cantidad de filas actualizadas.
  Ultima modificacion: 2026-12-09 (tarea #7163, parametro ES_MEJORA)
*/
BEGIN

  IF (:COD_VENDEDOR IS NULL) THEN
  BEGIN
    SELECT S.COD_VENDEDOR
    FROM SERVICIO_SEPELIO S
    WHERE S.COD_SERVICIO_SEPELIO = :COD_SERVICIO_SEPELIO
    INTO :COD_VENDEDOR;
  END

  UPDATE SERVICIO_SEPELIO_ARTICULOS S
  SET S.MONTO = :MONTO,
  S.DESCUENTO  =      :DESCUENTO,
  S.CANTIDAD = :CANTIDAD, S.COD_VENDEDOR = :COD_VENDEDOR ,s.FECHA_SOLICITUD_PARQUE=:FECHA_SOLICITUD_PARQUE,
  s.HORA_SOLICITUD_PARQUE=:HORA_SOLICITUD_PARQUE,
  S.ES_MEJORA = COALESCE(:ES_MEJORA, S.ES_MEJORA)
  WHERE S.COD_ARTICULO = :COD_ARTICULO AND S.COD_SERVICIO_SEPELIO = :COD_SERVICIO_SEPELIO
  AND S.ORDEN= :ORDEN;

  RESULTADO   = ROW_COUNT;

  SUSPEND;


END^

SET TERM ; ^
