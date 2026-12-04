-- Change: jr-tarea-7011-orden-conceptos-plantilla-liq | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-27
-- Change: jr-tarea-7011-orden-conceptos-plantilla-liq
-- Formulario: abm/plantilla_liquidacion_haberes (100924740)
-- SP nuevo: sube o baja un concepto de la plantilla de liquidación intercambiando su ORDEN con el
-- concepto vecino (anterior o siguiente) de la misma plantilla en DET_PLANTILLAS_LIQUIDACIONES.
-- Inverso: DROP PROCEDURE PROC_UPD_ORDEN_DET_PLANT_LIQ;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_UPD_ORDEN_DET_PLANT_LIQ (
    P_COD_PLANTILLA_LIQUIDACION INTEGER,
    P_COD_CONCEPTO INTEGER,
    P_DIRECCION SMALLINT
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_UPD_ORDEN_DET_PLANT_LIQ
  Descripcion: Intercambia el ORDEN del concepto P_COD_CONCEPTO de la plantilla
               P_COD_PLANTILLA_LIQUIDACION con el del concepto vecino: el de ORDEN inmediato
               anterior si P_DIRECCION = -1 (subir) o el inmediato siguiente si P_DIRECCION = 1
               (bajar). Contempla huecos en el ORDEN. Para no violar la PK
               (COD_PLANTILLA_LIQUIDACION, ORDEN) usa como valor transitorio -ORDEN actual: supone
               que los ORDEN de la tabla son siempre positivos. Las excepciones de la base no se
               capturan: se propagan al llamador y deshacen los UPDATE de esta invocacion.
  Ultima modificacion: 2026-11-27
*/
DECLARE VARIABLE V_ORDEN_ACTUAL INTEGER;
DECLARE VARIABLE V_ORDEN_VECINO INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_PLANTILLA_LIQUIDACION IS NULL OR P_COD_CONCEPTO IS NULL OR P_DIRECCION IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Faltan datos para mover el concepto (plantilla, concepto o direccion).';
    SUSPEND;
    EXIT;
  END

  IF (P_DIRECCION NOT IN (-1, 1)) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Direccion invalida: debe ser -1 (subir) o 1 (bajar).';
    SUSPEND;
    EXIT;
  END

  V_ORDEN_ACTUAL = NULL;
  SELECT D.ORDEN
    FROM DET_PLANTILLAS_LIQUIDACIONES D
   WHERE D.COD_PLANTILLA_LIQUIDACION = :P_COD_PLANTILLA_LIQUIDACION
     AND D.COD_CONCEPTO = :P_COD_CONCEPTO
    INTO :V_ORDEN_ACTUAL;

  IF (V_ORDEN_ACTUAL IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'El concepto no pertenece a la plantilla.';
    SUSPEND;
    EXIT;
  END

  IF (P_DIRECCION = -1) THEN
    SELECT MAX(D.ORDEN)
      FROM DET_PLANTILLAS_LIQUIDACIONES D
     WHERE D.COD_PLANTILLA_LIQUIDACION = :P_COD_PLANTILLA_LIQUIDACION
       AND D.ORDEN < :V_ORDEN_ACTUAL
      INTO :V_ORDEN_VECINO;
  ELSE
    SELECT MIN(D.ORDEN)
      FROM DET_PLANTILLAS_LIQUIDACIONES D
     WHERE D.COD_PLANTILLA_LIQUIDACION = :P_COD_PLANTILLA_LIQUIDACION
       AND D.ORDEN > :V_ORDEN_ACTUAL
      INTO :V_ORDEN_VECINO;

  IF (V_ORDEN_VECINO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    IF (P_DIRECCION = -1) THEN
      MENSAJE_ERROR = 'El concepto ya es el primero de la plantilla.';
    ELSE
      MENSAJE_ERROR = 'El concepto ya es el último de la plantilla.';
    SUSPEND;
    EXIT;
  END

  UPDATE DET_PLANTILLAS_LIQUIDACIONES
     SET ORDEN = -:V_ORDEN_ACTUAL
   WHERE COD_PLANTILLA_LIQUIDACION = :P_COD_PLANTILLA_LIQUIDACION
     AND ORDEN = :V_ORDEN_ACTUAL;

  UPDATE DET_PLANTILLAS_LIQUIDACIONES
     SET ORDEN = :V_ORDEN_ACTUAL
   WHERE COD_PLANTILLA_LIQUIDACION = :P_COD_PLANTILLA_LIQUIDACION
     AND ORDEN = :V_ORDEN_VECINO;

  UPDATE DET_PLANTILLAS_LIQUIDACIONES
     SET ORDEN = :V_ORDEN_VECINO
   WHERE COD_PLANTILLA_LIQUIDACION = :P_COD_PLANTILLA_LIQUIDACION
     AND ORDEN = -:V_ORDEN_ACTUAL;

  SUSPEND;
END^

SET TERM ; ^
