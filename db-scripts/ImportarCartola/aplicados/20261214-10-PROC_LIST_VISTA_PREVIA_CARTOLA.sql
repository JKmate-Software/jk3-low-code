-- Change: dreg-importar-cartola-solo-nuevos | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-14
-- 10 - PROC_LIST_VISTA_PREVIA_CARTOLA (modificación): muestra solo las líneas nuevas y cuenta las ya importadas.
-- Base destino: DESARROLLO. Misma firma de entrada; agrega dos salidas al final. Requiere 01.
-- Respaldo previo: rollback/10-PROC_LIST_VISTA_PREVIA_CARTOLA-rollback.sql (task 1.1).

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
    LINEAS_SIN_FECHA INTEGER,
    LINEAS_YA_IMPORTADAS INTEGER,
    EXISTENTES_AUSENTES INTEGER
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
    LINEAS_SIN_FECHA. Si el período ya tiene cartola, las líneas ya importadas (misma fecha, DEBE, HABER,
    CONCEPTO y COD_MOVIMIENTO_BANCO; con repeticiones se compara por cantidad) no se muestran ni suman: se
    cuentan en LINEAS_YA_IMPORTADAS. TOTAL_LINEAS y los totales son los de las líneas nuevas, que son las que
    importa PROC_IMPORT_CARTOLA. EXISTENTES_AUSENTES = filas del período, dentro del rango de fechas del
    archivo, que el archivo ya no trae (no se tocan). Sin líneas nuevas pero con ya importadas: una fila de
    resumen con NRO_LINEA nulo.
  Última modificación: 2026-11-18 dreg - change dreg-importar-cartola-entendible: creación.
  2026-11-19 dreg - change dreg-importar-cartola-excel: líneas sin fecha fuera de la lista y contadas.
  2026-12-14 dreg - change dreg-importar-cartola-solo-nuevos: líneas ya importadas fuera de la lista y contadas;
    EXISTENTES_AUSENTES.
*/
DECLARE VARIABLE V_DESDE DATE;
DECLARE VARIABLE V_HASTA DATE;
DECLARE VARIABLE V_BANCO_CUENTA INTEGER;
DECLARE VARIABLE V_BANCO_FORMATO INTEGER;
DECLARE VARIABLE V_LEIDAS INTEGER;
DECLARE VARIABLE V_MIN DATE;
DECLARE VARIABLE V_MAX DATE;
DECLARE VARIABLE V_EXISTENTES INTEGER;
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

  -- Líneas nuevas = las que el período todavía no tiene (YA = 0); las ya importadas solo se cuentan
  WITH LINEAS AS (
      SELECT L.NRO_LINEA, L.FECHA, L.DEBE, L.HABER, L.CONCEPTO, L.COD_MOVIMIENTO_BANCO, L.SIN_FECHA,
        ROW_NUMBER() OVER (PARTITION BY L.FECHA, COALESCE(L.DEBE, 0), COALESCE(L.HABER, 0), L.CONCEPTO, L.COD_MOVIMIENTO_BANCO
          ORDER BY L.NRO_LINEA) AS ORDEN
      FROM PRV_LEER_LINEAS_CARTOLA(:P_COD_FORMATO, :P_TEXTO) L
    ),
    MARCADAS AS (
      SELECT X.NRO_LINEA, X.FECHA, X.DEBE, X.HABER, X.CONCEPTO, X.COD_MOVIMIENTO_BANCO, X.SIN_FECHA,
        IIF(X.SIN_FECHA = 0 AND X.ORDEN <= (SELECT COUNT(*) FROM CARTOLAS_BANCOS C
        WHERE C.COD_CONCILIACION_BANCARIA = :P_COD_CONCILIACION
          AND C.FECHA IS NOT DISTINCT FROM X.FECHA
          AND COALESCE(C.DEBE, 0) = COALESCE(X.DEBE, 0)
          AND COALESCE(C.HABER, 0) = COALESCE(X.HABER, 0)
          AND C.CONCEPTO IS NOT DISTINCT FROM X.CONCEPTO
          AND C.COD_MOVIMIENTO_BANCO IS NOT DISTINCT FROM X.COD_MOVIMIENTO_BANCO), 1, 0) AS YA
      FROM LINEAS X
    )
    SELECT COALESCE(SUM(IIF(M.SIN_FECHA = 0 AND M.YA = 0, 1, 0)), 0),
      COALESCE(SUM(IIF(M.SIN_FECHA = 0 AND M.YA = 0, M.HABER, 0)), 0),
      COALESCE(SUM(IIF(M.SIN_FECHA = 0 AND M.YA = 0, M.DEBE, 0)), 0),
      COALESCE(SUM(IIF(M.SIN_FECHA = 0 AND M.YA = 0 AND (M.FECHA < :V_DESDE OR M.FECHA > :V_HASTA), 1, 0)), 0),
      COALESCE(SUM(M.SIN_FECHA), 0),
      COALESCE(SUM(M.YA), 0),
      MIN(IIF(M.SIN_FECHA = 0, M.FECHA, NULL)),
      MAX(IIF(M.SIN_FECHA = 0, M.FECHA, NULL))
    FROM MARCADAS M
  INTO :TOTAL_LINEAS, :TOTAL_DEBITOS, :TOTAL_CREDITOS, :LINEAS_FUERA_PERIODO, :LINEAS_SIN_FECHA,
    :LINEAS_YA_IMPORTADAS, :V_MIN, :V_MAX;

  EXISTENTES_AUSENTES = 0;
  IF (:V_MIN IS NOT NULL) THEN
  BEGIN
    SELECT COUNT(*)
    FROM CARTOLAS_BANCOS C
    WHERE C.COD_CONCILIACION_BANCARIA = :P_COD_CONCILIACION AND C.FECHA BETWEEN :V_MIN AND :V_MAX
    INTO :V_EXISTENTES;
    EXISTENTES_AUSENTES = MAXVALUE(:V_EXISTENTES - :LINEAS_YA_IMPORTADAS, 0);
  END

  V_LEIDAS = :TOTAL_LINEAS + :LINEAS_YA_IMPORTADAS;

  IF (:V_LEIDAS = 0) THEN
  BEGIN
    RESULTADO = 0;
    IF (:LINEAS_SIN_FECHA > 0) THEN
      MENSAJE_ERROR = 'Con este formato ninguna línea del archivo tiene fecha (' || :LINEAS_SIN_FECHA || ' sin fecha). Revise la columna de la fecha y las líneas de encabezado a saltar del formato.';
    ELSE
      MENSAJE_ERROR = 'Con este formato no se leyó ningún movimiento del archivo. Revise las líneas de encabezado a saltar y el separador de columnas del formato.';
    SUSPEND;
    EXIT;
  END

  IF (:TOTAL_LINEAS = 0) THEN
  BEGIN
    -- Todo lo del archivo ya estaba importado: una fila de resumen sin línea
    NRO_LINEA = NULL;
    FECHA = NULL;
    CONCEPTO = NULL;
    DEBITO = NULL;
    CREDITO = NULL;
    COD_MOVIMIENTO_BANCO = NULL;
    FUERA_PERIODO = 0;
    SUSPEND;
    EXIT;
  END

  FOR
    WITH LINEAS AS (
      SELECT L.NRO_LINEA, L.FECHA, L.DEBE, L.HABER, L.CONCEPTO, L.COD_MOVIMIENTO_BANCO, L.SIN_FECHA,
        ROW_NUMBER() OVER (PARTITION BY L.FECHA, COALESCE(L.DEBE, 0), COALESCE(L.HABER, 0), L.CONCEPTO, L.COD_MOVIMIENTO_BANCO
          ORDER BY L.NRO_LINEA) AS ORDEN
      FROM PRV_LEER_LINEAS_CARTOLA(:P_COD_FORMATO, :P_TEXTO) L
    ),
    MARCADAS AS (
      SELECT X.NRO_LINEA, X.FECHA, X.DEBE, X.HABER, X.CONCEPTO, X.COD_MOVIMIENTO_BANCO, X.SIN_FECHA,
        IIF(X.SIN_FECHA = 0 AND X.ORDEN <= (SELECT COUNT(*) FROM CARTOLAS_BANCOS C
        WHERE C.COD_CONCILIACION_BANCARIA = :P_COD_CONCILIACION
          AND C.FECHA IS NOT DISTINCT FROM X.FECHA
          AND COALESCE(C.DEBE, 0) = COALESCE(X.DEBE, 0)
          AND COALESCE(C.HABER, 0) = COALESCE(X.HABER, 0)
          AND C.CONCEPTO IS NOT DISTINCT FROM X.CONCEPTO
          AND C.COD_MOVIMIENTO_BANCO IS NOT DISTINCT FROM X.COD_MOVIMIENTO_BANCO), 1, 0) AS YA
      FROM LINEAS X
    )
    SELECT FIRST 20 M.NRO_LINEA, M.FECHA, M.CONCEPTO, M.HABER, M.DEBE, M.COD_MOVIMIENTO_BANCO
    FROM MARCADAS M
    WHERE M.SIN_FECHA = 0 AND M.YA = 0
    ORDER BY M.NRO_LINEA
    INTO :NRO_LINEA, :FECHA, :CONCEPTO, :DEBITO, :CREDITO, :COD_MOVIMIENTO_BANCO
  DO
  BEGIN
    FUERA_PERIODO = IIF(:FECHA < :V_DESDE OR :FECHA > :V_HASTA, 1, 0);
    SUSPEND;
  END
END^

SET TERM ; ^