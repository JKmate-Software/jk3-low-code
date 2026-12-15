-- Change: dreg-importar-cartola-entendible | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 03 - PROC_LIST_VISTA_PREVIA_CARTOLA (nuevo)
-- Change: dreg-importar-cartola-entendible | Task: 1.4 | Base destino: DESARROLLO
-- Vista previa de la importación: primeras 20 líneas leídas y totales, sin grabar. Requiere 01.
-- Inverso: DROP PROCEDURE PROC_LIST_VISTA_PREVIA_CARTOLA;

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
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_LIST_VISTA_PREVIA_CARTOLA
  Descripción: Lee la cartola con el formato, sin grabar nada, y devuelve las primeras 20 líneas en
    el idioma del banco (DEBITO = cargo, CREDITO = abono) con FUERA_PERIODO = 1 si la fecha cae fuera
    del extracto del período. Cada fila repite los totales de todo el archivo (líneas, débitos,
    créditos, líneas fuera del período) y BANCO_DISTINTO = 1 si el banco del formato no es el de la
    cuenta del período. Sin líneas: una fila con RESULTADO = 0 y MENSAJE_ERROR. Un valor que el
    formato no puede convertir propaga el error de la base.
  Última modificación: 2026-11-18 dreg - change dreg-importar-cartola-entendible: creación.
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

  SELECT COUNT(*), COALESCE(SUM(L.HABER), 0), COALESCE(SUM(L.DEBE), 0),
    COALESCE(SUM(IIF(L.FECHA < :V_DESDE OR L.FECHA > :V_HASTA, 1, 0)), 0)
  FROM PRV_LEER_LINEAS_CARTOLA(:P_COD_FORMATO, :P_TEXTO) L
  INTO :TOTAL_LINEAS, :TOTAL_DEBITOS, :TOTAL_CREDITOS, :LINEAS_FUERA_PERIODO;

  IF (:TOTAL_LINEAS = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Con este formato no se leyó ningún movimiento del archivo. Revise las líneas de encabezado a saltar y el separador de columnas del formato.';
    SUSPEND;
    EXIT;
  END

  FOR
    SELECT FIRST 20 L.NRO_LINEA, L.FECHA, L.CONCEPTO, L.HABER, L.DEBE, L.COD_MOVIMIENTO_BANCO
    FROM PRV_LEER_LINEAS_CARTOLA(:P_COD_FORMATO, :P_TEXTO) L
    INTO :NRO_LINEA, :FECHA, :CONCEPTO, :DEBITO, :CREDITO, :COD_MOVIMIENTO_BANCO
  DO
  BEGIN
    FUERA_PERIODO = IIF(:FECHA < :V_DESDE OR :FECHA > :V_HASTA, 1, 0);
    SUSPEND;
  END
END^

SET TERM ; ^