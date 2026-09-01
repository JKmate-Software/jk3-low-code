-- Origen: ticket 74387 / change OpenSpec ticket-74387-mostrar-productos-adicionales-contrato
-- (ver tasks.md, task 4.5 — hallazgo del testing manual con Claude in Chrome).
--
-- Bug: PROC_DELETE_ADIC_IND (detrás del webservice ws_crm_quitar_plan_grupal_a_contrato) borra
-- de CONFIG_CLIENTE_SERV_ADIC_TEMP filtrando por "C.ORDEN = :PORDEN". Pero el cliente
-- (100841137-modificarcontratos/eventos/100841137-FORM_SCRIPTS.js, función clickPlanAdicInd())
-- manda en PORDEN el valor de ORDEN_DET_CFG (el plan adicional puntual de ese beneficiario),
-- no C.ORDEN (el orden del beneficiario dentro del contrato). Ambos valores coinciden por
-- casualidad solo cuando se quita el PRIMER plan adicional del titular (ambos = 1); en cualquier
-- otro caso el WHERE no matchea ninguna fila, el DELETE borra 0 filas, y como RESULTADO queda
-- fijo en 1 (no refleja ROW_COUNT), el cliente nunca detecta que la baja no persistió.
--
-- Confirmado en vivo contra DESARROLLO (COD_CONFIGURACION=652064, 2026-08-27): el checkbox no
-- queda destildado y, tras recargar el formulario, el plan sigue asociado.
--
-- No es un bug introducido por el change de ticket-74387 — clickPlanAdicInd() nunca tocó los
-- parámetros que arma para esta llamada (PCOD_CONFIGURACION, PCOD_CLIENTE, PORDEN).
--
-- Fix: filtrar por C.ORDEN_DET_CFG (no C.ORDEN). RESULTADO se deja fijo en 1 a propósito —
-- así debe comportarse el procedure (confirmado por Diego), no se toca ese campo de salida.
--
-- PENDIENTE DE CONFIRMACIÓN — no ejecutar sin validación explícita del desarrollador.

ALTER PROCEDURE PROC_DELETE_ADIC_IND (
    PCOD_CONFIGURACION INTEGER,
    PCOD_CLIENTE INTEGER,
    PORDEN INTEGER
)
RETURNS (
    RESULTADO INTEGER,
    ERROR VARCHAR(50)
)
AS
DECLARE VARIABLE ORDEN INTEGER;
DECLARE VARIABLE ORDEN_REMPLAZA INTEGER;
DECLARE VARIABLE COD_PLAN INTEGER;
BEGIN
  -- BORRAR EL PLAN ADICIONAL SELECCIONADO
  DELETE FROM CONFIG_CLIENTE_SERV_ADIC_TEMP C
  WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
  AND C.ORDEN_DET_CFG = :PORDEN        -- corregido (antes: C.ORDEN = :PORDEN)
  AND C.COD_CLIENTE = :PCOD_CLIENTE;

  RESULTADO = 1;

  ORDEN_REMPLAZA = 0;
  -- REORDENAR LOS CAMPOS ORDEN
  FOR
    SELECT C.ORDEN_DET_CFG
    FROM CONFIG_CLIENTE_SERV_ADIC_TEMP C
    WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND C.COD_CLIENTE = :PCOD_CLIENTE
    ORDER BY C.ORDEN_DET_CFG ASC
    INTO :ORDEN
  DO
  BEGIN
    ORDEN_REMPLAZA = ORDEN_REMPLAZA + 1;

    UPDATE CONFIG_CLIENTE_SERV_ADIC_TEMP C
    SET C.ORDEN_FILA_REMPLAZA = :ORDEN_REMPLAZA
    WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
    AND C.ORDEN_DET_CFG = :ORDEN
    AND C.COD_CLIENTE = :PCOD_CLIENTE;
  END

  UPDATE CONFIG_CLIENTE_SERV_ADIC_TEMP C
  SET C.ORDEN_DET_CFG = C.ORDEN_FILA_REMPLAZA
  WHERE C.COD_CONFIGURACION = :PCOD_CONFIGURACION
  AND C.COD_CLIENTE = :PCOD_CLIENTE;

  SUSPEND;
END
