-- Change: dreg-importar-cartola-excel | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-19
-- 03 - PROC_LIST_VISTA_PREVIA_CARTOLA (modificación): sin las líneas sin fecha y con LINEAS_SIN_FECHA.
-- Base destino: DESARROLLO. Misma firma de entrada; agrega una salida al final. Requiere 01.
-- Respaldo previo: rollback/03-PROC_LIST_VISTA_PREVIA_CARTOLA-rollback.sql (task 1.1).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_VISTA_PREVIA_CARTOLA (
    P_COD_FORMATO INTEGER,
    P_TEXTO BLOB SUB_TYPE TEXT,
    P_COD_CONCILIACION INTEGER
)
RETURNS (
    NRO_LINEA INTEGER,
    FECHA DATE,
    CONCEPTO VARCHAR(100),
    DEBITO NUMERIC(18, 3),
    CREDITO NUMERIC(18, 3),
    COD_MOVIMIENTO_BANCO VARCHAR(30),
    FUERA_PERIODO SMALLINT,
    TOTAL_LINEAS INTEGER,
    TOTAL_DEBITOS NUMERIC(18, 3),
    TOTAL_CREDITOS NUMERIC(18, 3),
    LINEAS_FUERA_PERIODO INTEGER,
    BANCO_DISTINTO SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    LINEAS_SIN_FECHA INTEGER
)
AS
/*
  Nombre: PROC_LIST_VISTA_PREVIA_CARTOLA
  Descripción: Lee la cartola con el formato, sin grabar nada, y devuelve las primeras 20 líneas en
    el idioma del banco (DEBITO = cargo, CREDITO = abono) con FUERA_PERIODO = 1 si la fecha cae fuera
    del extracto del período. Cada fila repite los totales de todo el archivo (líneas, débitos,
    créditos, líneas fuera del período) y BANCO_DISTINTO = 1 si el banco del formato no es el de la
    cuenta del período. Sin líneas: una fila con RESULTADO = 0 y MENSAJE_ERROR. Un valor que el
    formato no puede convertir propaga el error de la base. Las líneas sin fecha de un formato con
    fecha (SIN_FECHA de PRV_LEER_LINEAS_CARTOLA) no se muestran ni suman: se cuentan en
    LINEAS_SIN_FECHA.
  Última modificación: 2026-11-18 dreg - change dreg-importar-cartola-entendible: creación.
  2026-11-19 dreg - change dreg-importar-cartola-excel: líneas sin fecha fuera de la lista y contadas.
*/
DECLARE VARIABLE V_DESDE DATE;
DECLARE VARIABLE V_HASTA DATE;
DECLARE VARIABLE V_BANCO_CUENTA INTEGER;
DECLARE VARIABLE V_BANCO_FORMATO INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  SELECT C.FECHA_EXTRACTO_DESDE, C.FECHA_EXTRACTO_HASTA, CF.COD_BANCO
  FROM CONCILIACIONES_BANCARIAS C
  LEFT JOIN CUENTAS_FONDOS CF ON CF.COD_CUENTA = C.COD_CUENTA_FONDO
  WHERE C.COD_CONCILIACION_BANCARIA = :P_COD_CONCILIACION
  INTO :V_DESDE, :V_HASTA, :V_BANCO_CUENTA;

  SELECT F.COD_BANCO
  FROM FORMATOS_CARTOLAS_BANCOS F
  WHERE F.COD_FORMATO_CARTOLA_BANCO = :P_COD_FORMATO
  INTO :V_BANCO_FORMATO;

  BANCO_DISTINTO = IIF(:V_BANCO_FORMATO IS NOT NULL AND :V_BANCO_CUENTA IS NOT NULL
    AND :V_BANCO_FORMATO <> :V_BANCO_CUENTA, 1, 0);

  SELECT COALESCE(SUM(IIF(L.SIN_FECHA = 1, 0, 1)), 0),
    COALESCE(SUM(IIF(L.SIN_FECHA = 1, 0, L.HABER)), 0),
    COALESCE(SUM(IIF(L.SIN_FECHA = 1, 0, L.DEBE)), 0),
    COALESCE(SUM(IIF(L.FECHA < :V_DESDE OR L.FECHA > :V_HASTA, 1, 0)), 0),
    COALESCE(SUM(L.SIN_FECHA), 0)
  FROM PRV_LEER_LINEAS_CARTOLA(:P_COD_FORMATO, :P_TEXTO) L
  INTO :TOTAL_LINEAS, :TOTAL_DEBITOS, :TOTAL_CREDITOS, :LINEAS_FUERA_PERIODO, :LINEAS_SIN_FECHA;

  IF (:TOTAL_LINEAS = 0) THEN
  BEGIN
    RESULTADO = 0;
    IF (:LINEAS_SIN_FECHA > 0) THEN
      MENSAJE_ERROR = 'Con este formato ninguna línea del archivo tiene fecha (' || :LINEAS_SIN_FECHA || ' sin fecha). Revise la columna de la fecha y las líneas de encabezado a saltar del formato.';
    ELSE
      MENSAJE_ERROR = 'Con este formato no se leyó ningún movimiento del archivo. Revise las líneas de encabezado a saltar y el separador de columnas del formato.';
    SUSPEND;
    EXIT;
  END

  FOR
    SELECT FIRST 20 L.NRO_LINEA, L.FECHA, L.CONCEPTO, L.HABER, L.DEBE, L.COD_MOVIMIENTO_BANCO
    FROM PRV_LEER_LINEAS_CARTOLA(:P_COD_FORMATO, :P_TEXTO) L
    WHERE L.SIN_FECHA = 0
    INTO :NRO_LINEA, :FECHA, :CONCEPTO, :DEBITO, :CREDITO, :COD_MOVIMIENTO_BANCO
  DO
  BEGIN
    FUERA_PERIODO = IIF(:FECHA < :V_DESDE OR :FECHA > :V_HASTA, 1, 0);
    SUSPEND;
  END
END^

SET TERM ; ^