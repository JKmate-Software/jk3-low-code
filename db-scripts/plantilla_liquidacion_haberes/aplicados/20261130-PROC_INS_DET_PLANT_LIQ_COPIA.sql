-- Change: jr-tarea-7011-copiar-conceptos-plantilla-liq | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-30
-- Change: jr-tarea-7011-copiar-conceptos-plantilla-liq
-- Formulario: abm/plantilla_liquidacion_haberes (100924740)
-- SP nuevo: reemplaza los conceptos de una plantilla de liquidacion por los de la plantilla de otro
-- empleado (Empleado Ejemplo), en el mismo orden. Borra los conceptos actuales de la plantilla
-- destino y copia solo concepto y orden; el resto de las columnas queda como en un alta del boton
-- Agregar (PROC_INSERTAR_DET_PLANT_LIQJK3): EN_CONTRIBUCION, EN_EXT_REM y EN_EXT_NO_REM en 0 y los
-- demas con el DEFAULT de la tabla.
-- Inverso: DROP PROCEDURE PROC_INS_DET_PLANT_LIQ_COPIA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_DET_PLANT_LIQ_COPIA (
    P_COD_PLANTILLA_LIQUIDACION INTEGER,
    P_COD_EMPLEADO_ORIGEN INTEGER
)
RETURNS (
    CANT_CONCEPTOS INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_INS_DET_PLANT_LIQ_COPIA
  Descripcion: Copia a la plantilla P_COD_PLANTILLA_LIQUIDACION los conceptos de la plantilla del
               empleado P_COD_EMPLEADO_ORIGEN. Primero borra todos los conceptos de la plantilla
               destino y despues inserta los del origen renumerando el ORDEN 1..N segun el ORDEN
               del origen (mismo orden relativo, sin huecos). Copia solo COD_CONCEPTO y ORDEN;
               EN_CONTRIBUCION, EN_EXT_REM y EN_EXT_NO_REM van en 0 y el resto toma el DEFAULT de
               DET_PLANTILLAS_LIQUIDACIONES. Devuelve en CANT_CONCEPTOS la cantidad copiada. Las
               excepciones de la base no se capturan: se propagan al llamador y deshacen el
               DELETE y los INSERT de esta invocacion.
  Ultima modificacion: 2026-11-30
*/
DECLARE VARIABLE V_COD_PLANTILLA_ORIGEN INTEGER;
DECLARE VARIABLE V_COD_EMPLEADO_DESTINO INTEGER;
BEGIN
  CANT_CONCEPTOS = 0;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_PLANTILLA_LIQUIDACION IS NULL OR P_COD_EMPLEADO_ORIGEN IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Faltan datos para copiar los conceptos (plantilla o empleado ejemplo).';
    SUSPEND;
    EXIT;
  END

  V_COD_EMPLEADO_DESTINO = NULL;
  SELECT P.COD_EMPLEADO
    FROM PLANTILLAS_LIQUIDACIONES P
   WHERE P.COD_PLANTILLA_LIQUIDACION = :P_COD_PLANTILLA_LIQUIDACION
    INTO :V_COD_EMPLEADO_DESTINO;

  IF (V_COD_EMPLEADO_DESTINO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No se encontro la plantilla de liquidacion. Guarde la plantilla antes de copiar conceptos.';
    SUSPEND;
    EXIT;
  END

  IF (V_COD_EMPLEADO_DESTINO = P_COD_EMPLEADO_ORIGEN) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'El empleado ejemplo es el mismo empleado de la plantilla.';
    SUSPEND;
    EXIT;
  END

  V_COD_PLANTILLA_ORIGEN = NULL;
  SELECT P.COD_PLANTILLA_LIQUIDACION
    FROM PLANTILLAS_LIQUIDACIONES P
   WHERE P.COD_EMPLEADO = :P_COD_EMPLEADO_ORIGEN
    INTO :V_COD_PLANTILLA_ORIGEN;

  IF (V_COD_PLANTILLA_ORIGEN IS NULL OR
      NOT EXISTS(SELECT 1
                   FROM DET_PLANTILLAS_LIQUIDACIONES D
                  WHERE D.COD_PLANTILLA_LIQUIDACION = :V_COD_PLANTILLA_ORIGEN)) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'El empleado ejemplo no tiene conceptos en su plantilla de liquidacion.';
    SUSPEND;
    EXIT;
  END

  DELETE FROM DET_PLANTILLAS_LIQUIDACIONES D
   WHERE D.COD_PLANTILLA_LIQUIDACION = :P_COD_PLANTILLA_LIQUIDACION;

  INSERT INTO DET_PLANTILLAS_LIQUIDACIONES (
      COD_PLANTILLA_LIQUIDACION, ORDEN, COD_CONCEPTO,
      EN_CONTRIBUCION, EN_EXT_REM, EN_EXT_NO_REM
  )
  SELECT :P_COD_PLANTILLA_LIQUIDACION,
         ROW_NUMBER() OVER (ORDER BY D.ORDEN),
         D.COD_CONCEPTO,
         0, 0, 0
    FROM DET_PLANTILLAS_LIQUIDACIONES D
   WHERE D.COD_PLANTILLA_LIQUIDACION = :V_COD_PLANTILLA_ORIGEN;

  CANT_CONCEPTOS = ROW_COUNT;

  SUSPEND;
END^

SET TERM ; ^
