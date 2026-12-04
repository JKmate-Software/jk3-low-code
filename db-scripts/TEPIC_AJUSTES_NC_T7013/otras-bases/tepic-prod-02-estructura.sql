-- Tarea 7013 | Change: apt-tarea-7013-asientos-ajuste-nc (design D2, D4, D5)
-- Base: tepic-prod. Con ok del desarrollador; cada sentencia con parametro `change`.
-- Objetos nuevos (no modifica ninguno existente):
--   TEPIC_AJUSTES_NC_T7013   tabla de traza (queda, como TEPIC_NCDOBLES_REHACER / TEPIC_NCDESC_REHACER)
--   TMP_T7013_AJ_CUENTA      staging: ajuste por origen, periodo y cuenta (descartable)
--   TMP_T7013_AJ_CC          staging: ajuste por centro de costo y sucursal (descartable)
--   TMP_EX_T7013_CONTROL     excepcion de control (descartable)
--   TMP_T7013_CARGAR_AJUSTE  SP de carga: un asiento por llamada (descartable)
-- Inverso (paso 99, al final del archivo): DROP en orden inverso. La traza NO se borra.

-- 1. Tablas -------------------------------------------------------------------------------------------------
CREATE TABLE TEPIC_AJUSTES_NC_T7013 (
  ORIGEN         VARCHAR(3)    NOT NULL,
  PERIODO        INTEGER       NOT NULL,
  COD_ASIENTO    INTEGER       NOT NULL,
  CODIGO         INTEGER       NOT NULL,
  FECHA          DATE          NOT NULL,
  DESCRIPCION    VARCHAR(50)   NOT NULL,
  TOTAL          DECIMAL(18,2) NOT NULL,
  N_LINEAS       INTEGER       NOT NULL,
  N_IMPUT        INTEGER       NOT NULL,
  USUARIO        VARCHAR(63),
  FECHA_PROCESO  TIMESTAMP     NOT NULL,
  CONSTRAINT PK_TEPIC_AJUSTES_NC_T7013 PRIMARY KEY (ORIGEN, PERIODO)
);

CREATE TABLE TMP_T7013_AJ_CUENTA (
  ORIGEN      VARCHAR(3)    NOT NULL,
  PERIODO     INTEGER       NOT NULL,
  COD_CUENTA  INTEGER       NOT NULL,
  DIF         DECIMAL(18,2) NOT NULL,
  CONSTRAINT PK_TMP_T7013_AJ_CUENTA PRIMARY KEY (ORIGEN, PERIODO, COD_CUENTA)
);

CREATE TABLE TMP_T7013_AJ_CC (
  ORIGEN            VARCHAR(3)    NOT NULL,
  PERIODO           INTEGER       NOT NULL,
  COD_CUENTA        INTEGER       NOT NULL,
  COD_CENTRO_COSTO  INTEGER       NOT NULL,
  COD_SUCURSAL      INTEGER       NOT NULL,
  DIF               DECIMAL(18,2) NOT NULL,
  CONSTRAINT PK_TMP_T7013_AJ_CC PRIMARY KEY (ORIGEN, PERIODO, COD_CUENTA, COD_CENTRO_COSTO, COD_SUCURSAL)
);

-- 2. Excepcion ----------------------------------------------------------------------------------------------
CREATE EXCEPTION TMP_EX_T7013_CONTROL 'Ajuste T7013: control fallido';

-- 3. SP de carga --------------------------------------------------------------------------------------------
SET TERM ^ ;

CREATE OR ALTER PROCEDURE TMP_T7013_CARGAR_AJUSTE (
  P_ORIGEN   VARCHAR(3),
  P_PERIODO  INTEGER
)
RETURNS (
  COD_ASIENTO  INTEGER,
  CODIGO       INTEGER,
  FECHA        DATE,
  TOTAL_DEBE   DECIMAL(18,2),
  TOTAL_HABER  DECIMAL(18,2),
  N_LINEAS     INTEGER,
  N_IMPUT      INTEGER
)
AS
/*
  Nombre: TMP_T7013_CARGAR_AJUSTE
  Descripcion: Carga en ASIENTOS / DET_ASIENTOS / IMPUTACIONES_DET_ASIENTOS el asiento de ajuste de un
               origen ('NCD' = tarea 6957, 'NCP' = tarea 6979) y un periodo AAAAMM, desde el staging
               TMP_T7013_AJ_CUENTA / TMP_T7013_AJ_CC, y lo registra en TEPIC_AJUSTES_NC_T7013.
               Un asiento por llamada. Sin WHEN: cualquier error deshace la llamada completa.
               SP operativo de un solo uso (TMP_), lo corre el agente; no lo invoca la app.
  Ultima modificacion: 2026-11-27
*/
DECLARE VARIABLE V_DESCRIPCION  VARCHAR(50);
DECLARE VARIABLE V_COD_CUENTA   INTEGER;
DECLARE VARIABLE V_DIF          DECIMAL(18,2);
DECLARE VARIABLE V_ITEM         INTEGER;
DECLARE VARIABLE V_CANT         INTEGER;
DECLARE VARIABLE V_SUMA         DECIMAL(18,2);
DECLARE VARIABLE V_CTA_ERR      INTEGER;
DECLARE VARIABLE V_ANIO         INTEGER;
DECLARE VARIABLE V_MES          INTEGER;
BEGIN
  /* Validaciones previas */
  IF (P_ORIGEN IS NULL OR P_ORIGEN NOT IN ('NCD', 'NCP') OR P_PERIODO IS NULL) THEN
    EXCEPTION TMP_EX_T7013_CONTROL 'Ajuste T7013: parametros invalidos';

  IF (EXISTS (SELECT 1 FROM TEPIC_AJUSTES_NC_T7013 T
              WHERE T.ORIGEN = :P_ORIGEN AND T.PERIODO = :P_PERIODO)) THEN
    EXCEPTION TMP_EX_T7013_CONTROL 'Ajuste T7013: ' || P_ORIGEN || ' ' || P_PERIODO || ' ya esta cargado';

  SELECT COUNT(*), COALESCE(SUM(C.DIF), 0)
  FROM TMP_T7013_AJ_CUENTA C
  WHERE C.ORIGEN = :P_ORIGEN AND C.PERIODO = :P_PERIODO
  INTO :V_CANT, :V_SUMA;

  IF (V_CANT = 0) THEN
    EXCEPTION TMP_EX_T7013_CONTROL 'Ajuste T7013: ' || P_ORIGEN || ' ' || P_PERIODO || ' sin filas en staging';

  IF (V_SUMA <> 0) THEN
    EXCEPTION TMP_EX_T7013_CONTROL 'Ajuste T7013: ' || P_ORIGEN || ' ' || P_PERIODO || ' no cierra (' || V_SUMA || ')';

  V_CTA_ERR = NULL;
  SELECT FIRST 1 CC.COD_CUENTA
  FROM TMP_T7013_AJ_CC CC
  WHERE CC.ORIGEN = :P_ORIGEN AND CC.PERIODO = :P_PERIODO
    AND NOT EXISTS (SELECT 1 FROM TMP_T7013_AJ_CUENTA C
                    WHERE C.ORIGEN = CC.ORIGEN AND C.PERIODO = CC.PERIODO AND C.COD_CUENTA = CC.COD_CUENTA)
  INTO :V_CTA_ERR;

  IF (V_CTA_ERR IS NOT NULL) THEN
    EXCEPTION TMP_EX_T7013_CONTROL 'Ajuste T7013: ' || P_ORIGEN || ' ' || P_PERIODO ||
      ' imputacion sin linea de cuenta (COD_CUENTA ' || V_CTA_ERR || ')';

  /* Cabecera: ultimo dia del mes, CODIGO correlativo de la empresa 1 / ejercicio 1.
     Anio y mes en variables INTEGER: en tepic-prod MOD devuelve un valor con decimales
     ("11.00000000000000"), que rompe el CAST a texto y a fecha (2026-11-27, task 4.1). */
  V_MES = MOD(P_PERIODO, 100);
  V_ANIO = (P_PERIODO - V_MES) / 100;

  FECHA = DATEADD(-1 DAY TO DATEADD(1 MONTH TO
            CAST(V_ANIO || '-' || V_MES || '-01' AS DATE)));

  /* TRIM: IIF con literales devuelve CHAR del largo mayor ('NC DESC  ', ' '). */
  V_DESCRIPCION = 'AJUSTE T7013 ' || TRIM(IIF(P_ORIGEN = 'NCD', 'NC DOBLES', 'NC DESC')) || ' ' ||
                  V_ANIO || '-' || TRIM(IIF(V_MES < 10, '0', '')) || V_MES;

  SELECT COALESCE(MAX(A.CODIGO), 0) + 1
  FROM ASIENTOS A
  WHERE A.COD_EMPRESA = 1 AND A.COD_DATO_EJERCICIO = 1
  INTO :CODIGO;

  COD_ASIENTO = GEN_ID(GEN_ASIENTOS, 1);

  INSERT INTO ASIENTOS (COD_ASIENTO, CODIGO, COD_DATO_EJERCICIO, DESCRIPCION, FECHA, COD_EMPRESA,
                        TIPO_ASIENTO, ES_NIF, ES_AJUSTE)
  VALUES (:COD_ASIENTO, :CODIGO, 1, :V_DESCRIPCION, :FECHA, 1, 'Diario', 0, 0);

  /* Detalle neto por cuenta + imputaciones netas por centro de costo (regla de PROC_IMPORTAR_ASIENTOS_CONTAB) */
  V_ITEM = 0;
  FOR
    SELECT C.COD_CUENTA, C.DIF
    FROM TMP_T7013_AJ_CUENTA C
    WHERE C.ORIGEN = :P_ORIGEN AND C.PERIODO = :P_PERIODO AND C.DIF <> 0
    ORDER BY C.COD_CUENTA
    INTO :V_COD_CUENTA, :V_DIF
  DO
  BEGIN
    V_ITEM = V_ITEM + 1;

    INSERT INTO DET_ASIENTOS (COD_ASIENTO, COD_CUENTA, ITEM, DEBE, HABER, LEYENDA)
    VALUES (:COD_ASIENTO, :V_COD_CUENTA, :V_ITEM,
            IIF(:V_DIF > 0, :V_DIF, 0), IIF(:V_DIF < 0, -:V_DIF, 0), 'AJUSTE T7013');

    INSERT INTO IMPUTACIONES_DET_ASIENTOS (COD_ASIENTO, COD_CUENTA, COD_CENTRO_COSTO, MONTO, DEBE,
                                           COD_SUCURSAL, ITEM_ASIENTO, PORCENTAJE)
    SELECT :COD_ASIENTO, CC.COD_CUENTA, CC.COD_CENTRO_COSTO, ABS(CC.DIF), IIF(CC.DIF > 0, 1, 0),
           CC.COD_SUCURSAL, :V_ITEM, 0
    FROM TMP_T7013_AJ_CC CC
    WHERE CC.ORIGEN = :P_ORIGEN AND CC.PERIODO = :P_PERIODO AND CC.COD_CUENTA = :V_COD_CUENTA
      AND CC.DIF <> 0;
  END

  /* Controles posteriores */
  SELECT COALESCE(SUM(D.DEBE), 0), COALESCE(SUM(D.HABER), 0), COUNT(*)
  FROM DET_ASIENTOS D
  WHERE D.COD_ASIENTO = :COD_ASIENTO
  INTO :TOTAL_DEBE, :TOTAL_HABER, :N_LINEAS;

  IF (TOTAL_DEBE <> TOTAL_HABER) THEN
    EXCEPTION TMP_EX_T7013_CONTROL 'Ajuste T7013: ' || P_ORIGEN || ' ' || P_PERIODO ||
      ' asiento desbalanceado (' || TOTAL_DEBE || ' / ' || TOTAL_HABER || ')';

  SELECT COUNT(*) FROM IMPUTACIONES_DET_ASIENTOS I WHERE I.COD_ASIENTO = :COD_ASIENTO INTO :N_IMPUT;

  V_CTA_ERR = NULL;
  SELECT FIRST 1 D.COD_CUENTA
  FROM DET_ASIENTOS D
  WHERE D.COD_ASIENTO = :COD_ASIENTO
    AND EXISTS (SELECT 1 FROM IMPUTACIONES_DET_ASIENTOS I
                WHERE I.COD_ASIENTO = D.COD_ASIENTO AND I.COD_CUENTA = D.COD_CUENTA AND I.ITEM_ASIENTO = D.ITEM)
    AND ABS((D.DEBE - D.HABER) -
            (SELECT SUM(IIF(I.DEBE = 1, I.MONTO, -I.MONTO)) FROM IMPUTACIONES_DET_ASIENTOS I
             WHERE I.COD_ASIENTO = D.COD_ASIENTO AND I.COD_CUENTA = D.COD_CUENTA AND I.ITEM_ASIENTO = D.ITEM)) > 0.01
  INTO :V_CTA_ERR;

  IF (V_CTA_ERR IS NOT NULL) THEN
    EXCEPTION TMP_EX_T7013_CONTROL 'Ajuste T7013: ' || P_ORIGEN || ' ' || P_PERIODO ||
      ' imputaciones no cuadran con la cuenta (COD_CUENTA ' || V_CTA_ERR || ')';

  /* Traza */
  INSERT INTO TEPIC_AJUSTES_NC_T7013 (ORIGEN, PERIODO, COD_ASIENTO, CODIGO, FECHA, DESCRIPCION, TOTAL,
                                      N_LINEAS, N_IMPUT, USUARIO, FECHA_PROCESO)
  VALUES (:P_ORIGEN, :P_PERIODO, :COD_ASIENTO, :CODIGO, :FECHA, :V_DESCRIPCION, :TOTAL_DEBE,
          :N_LINEAS, :N_IMPUT, CURRENT_USER, CURRENT_TIMESTAMP);

  SUSPEND;
END^

SET TERM ; ^

-- 99. Inverso (solo al limpiar; ver apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md) ------------
-- DROP PROCEDURE TMP_T7013_CARGAR_AJUSTE;
-- DROP EXCEPTION TMP_EX_T7013_CONTROL;
-- DROP TABLE TMP_T7013_AJ_CC;
-- DROP TABLE TMP_T7013_AJ_CUENTA;
-- TEPIC_AJUSTES_NC_T7013 no se borra (traza). Si nunca se cargo nada: DROP TABLE TEPIC_AJUSTES_NC_T7013;
