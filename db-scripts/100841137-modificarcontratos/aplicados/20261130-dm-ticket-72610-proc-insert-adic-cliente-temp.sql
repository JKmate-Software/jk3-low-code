-- Change: dm-ticket-72610-adicional-cliente-plantilla | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-30
-- Change: dm-ticket-72610-adicional-cliente-plantilla (Ticket JKmate #72610)
-- Objeto: PROC_INSERT_ADIC (existente, CREATE OR ALTER)
-- Rollback: db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-proc-insert-adic-cliente-temp-rollback.sql
-- Parte de la versión vigente en DESARROLLO (6 parámetros, ORDEN_DET_CFG por config + cliente).
-- Cambios:
--   1. COD_CLIENTE del adicional = el del integrante en CONFIG_CUOTA_PER_CLI_TEMP para
--      (COD_CONFIGURACION, ORDEN); si no hay integrante, el PCOD_CLIENTE recibido.
--      Se resuelve ANTES del MAX de ORDEN_DET_CFG (la PK incluye COD_CLIENTE).
--   2. COD_VENDEDOR opcional (DEFAULT NULL); si llega nulo, se toma de CONFIG_CUOTAS_PER_TEMP.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INSERT_ADIC (
    PCOD_CONFIGURACION INTEGER,
    PCOD_CLIENTE INTEGER,
    PORDEN INTEGER,
    PCOD_PLAN INTEGER,
    FECHA DATE,
    COD_VENDEDOR INTEGER = NULL
)
RETURNS (
    RESULTADO INTEGER,
    ERROR VARCHAR(50)
)
AS
/*
  Nombre: PROC_INSERT_ADIC
  Descripción: Agrega un plan adicional individual a un integrante de una configuración temporal
               (CONFIG_CLIENTE_SERV_ADIC_TEMP). El COD_CLIENTE se toma del integrante en
               CONFIG_CUOTA_PER_CLI_TEMP por ORDEN, para que el adicional entre en la cotización
               aunque el formulario envíe la persona real (PRE_CONFIG_CLIENTE) y la configuración
               temporal siga con el cliente plantilla hasta auditoría.
  Última modificación: 2026-11-30 - DM - Ticket #72610 (cliente del integrante y vendedor opcional)
*/
DECLARE VARIABLE ORDEN_DET_CFG INTEGER;
DECLARE VARIABLE COD_CLIENTE_TEMP INTEGER;
BEGIN
  ERROR = '';

  IF (:FECHA IS NULL) THEN
    FECHA = CURRENT_DATE;

  COD_CLIENTE_TEMP = NULL;

  SELECT FIRST 1 C.COD_CLIENTE
  FROM CONFIG_CUOTA_PER_CLI_TEMP C
  WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
  AND C.ORDEN = :PORDEN
  INTO :COD_CLIENTE_TEMP;

  IF (:COD_CLIENTE_TEMP IS NOT NULL) THEN
    PCOD_CLIENTE = :COD_CLIENTE_TEMP;

  IF (:COD_VENDEDOR IS NULL) THEN
  BEGIN
    SELECT FIRST 1 C.COD_VENDEDOR
    FROM CONFIG_CUOTAS_PER_TEMP C
    WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
    INTO :COD_VENDEDOR;
  END

  SELECT MAX(C.ORDEN_DET_CFG)
  FROM CONFIG_CLIENTE_SERV_ADIC_TEMP C
  WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
  AND C.COD_CLIENTE = :PCOD_CLIENTE
  INTO :ORDEN_DET_CFG;

  IF (:ORDEN_DET_CFG IS NULL) THEN
  BEGIN
    ORDEN_DET_CFG = 0;
  END

  ORDEN_DET_CFG = :ORDEN_DET_CFG + 1;

  INSERT INTO CONFIG_CLIENTE_SERV_ADIC_TEMP (
    COD_CONFIGURACION, ORDEN, COD_CLIENTE, ORDEN_DET_CFG,
    FECHA_ALTA, COD_PLAN_SERVICIO_SOCIAL, FECHA_HABILITACION,
    IMPORTE, COD_VENDEDOR, IMPORTE_ORIGINAL
  ) VALUES (
    :PCOD_CONFIGURACION, :PORDEN, :PCOD_CLIENTE, :ORDEN_DET_CFG,
    :FECHA, :PCOD_PLAN, :FECHA,
    0, :COD_VENDEDOR, 0
  );

  RESULTADO = ROW_COUNT;
  SUSPEND;
END^

SET TERM ; ^
