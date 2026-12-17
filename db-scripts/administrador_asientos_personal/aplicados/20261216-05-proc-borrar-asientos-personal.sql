-- Change: rg-ticket-75293-administrador-asientos-personal | Task: 1.8 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-16
-- Modifica un objeto existente. Respaldo: rollback/05-proc-borrar-asientos-personal-rollback.sql
-- Cambia la salida (RESULTADO INTEGER -> RESULTADO SMALLINT + MENSAJE_ERROR).
-- Sin consumidores (JKMT_DONDE_SE_USA vacío, sin uso en Delphi).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_BORRAR_ASIENTOS_PERSONAL (
    FILTRO_ENTRA INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_BORRAR_ASIENTOS_PERSONAL
  Descripcion: Elimina los asientos de módulos de las liquidaciones cargadas en
               TABLA_TEMPORAL_FILTRO (CLAVE_UNICA = COD_LIQUIDACION). Rechaza todo si alguno está
               contabilizado (COD_ASIENTO_CONTABLE no nulo) o si alguna liquidación cae en un
               período cerrado MOD_PERSON (misma regla que PROC_BORRAR_ASIENTOS_COMPRAS y que
               Btn_EliminarAsientosClick del desktop). Al terminar borra el filtro.
  Ultima modificacion: 2026-12-16
*/
DECLARE VARIABLE V_EXISTE SMALLINT;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (:FILTRO_ENTRA IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el filtro de liquidaciones.';
    SUSPEND;
    EXIT;
  END

  V_EXISTE = 0;
  SELECT FIRST 1 1
  FROM TABLA_TEMPORAL_FILTRO T
  INNER JOIN LIQUIDACIONES L ON L.COD_LIQUIDACION = T.CLAVE_UNICA
  INNER JOIN PERIODOS_LIQUIDACIONES PL ON PL.COD_PERIODO = L.COD_PERIODO
  INNER JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = PL.COD_TIPO_COMPROBANTE
  WHERE T.FILTRO = :FILTRO_ENTRA
    AND EXISTS (SELECT 1
                FROM PERIODOS_CERRADOS P
                WHERE P.MODULO = 'MOD_PERSON'
                  AND P.COD_EMPRESA = TC.COD_EMPRESA
                  AND PL.FECHA_CONTABLE BETWEEN P.FECHA_DESDE AND P.FECHA_HASTA)
  INTO :V_EXISTE;

  IF (:V_EXISTE = 1) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Hay liquidaciones con fecha contable dentro de un período cerrado de Personal.';
    SUSPEND;
    EXIT;
  END

  V_EXISTE = 0;
  SELECT FIRST 1 1
  FROM TABLA_TEMPORAL_FILTRO T
  INNER JOIN ASIENTOS_MODULOS A ON A.COD_LIQUIDACION = T.CLAVE_UNICA
  WHERE T.FILTRO = :FILTRO_ENTRA
    AND A.COD_ASIENTO_CONTABLE IS NOT NULL
  INTO :V_EXISTE;

  IF (:V_EXISTE = 1) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Hay asientos contabilizados: no se pueden eliminar hasta anular el asiento contable.';
    SUSPEND;
    EXIT;
  END

  DELETE FROM ASIENTOS_MODULOS AM
  WHERE AM.COD_LIQUIDACION IN (SELECT T.CLAVE_UNICA
                               FROM TABLA_TEMPORAL_FILTRO T
                               WHERE T.FILTRO = :FILTRO_ENTRA);

  DELETE FROM TABLA_TEMPORAL_FILTRO T
  WHERE T.FILTRO = :FILTRO_ENTRA;

  SUSPEND;
END^

SET TERM ; ^
