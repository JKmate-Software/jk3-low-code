-- Change: apt-tarea-6831-diot-comprobante-construccion | Task: 2.3 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-18
-- Change: apt-tarea-6831-diot-comprobante-construccion | Tarea 6831 | Ticket 73822
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador.
--   Excepcion DIOT acordada (design.md D1): no pasa por DESARROLLO; el desarrollador lo sube al
--   repositorio de migraciones al terminar los cambios de DIOT.
-- Destructivo: CREATE OR ALTER de PROC_EXPORTAR_DIOT existente. Mismas 3 entradas y 54 salidas; P_COL_38 pasa
--   de INTEGER a NUMERIC(18,2). Los renglones con IVA de comprobantes con ES_CONSTRUCCION_DIOT = 1 van a
--   P_COL_16 (neto) y P_COL_38 (IVA), fuera de 12/22/23/36 y sin factor (design.md D5).
-- Respaldo: rollback/tepic-prod-04-proc_exportar_diot_no_computable-rollback.sql
-- Orden: aplicar DESPUES de 03-proc_exportar_diot_borrador_no_computable.sql (lee B.ES_CONSTRUCCION_DIOT).
-- Parte de aplicados/20261117-03-proc_exportar_diot_omitir_articulos.sql, igual a la version vigente en
--   tepic-prod (6270 caracteres, encabezado "2026-11-17 - apt-diot-omitir-articulos"); task 2.1 lo verifica.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT (
  P_MES INTEGER,
  P_ANIO INTEGER,
  P_FACTOR NUMERIC(18,4))
RETURNS (
  TIPO_TERCERO VARCHAR(2),
  TIPO_OPERACION VARCHAR(2),
  REGISTRO_FEDERAL_CONTRIBUYENTES VARCHAR(30),
  NUMERO_FISCAL VARCHAR(30),
  NOMBRE_EXTRANJERO VARCHAR(100),
  PAIS_RESIDENCIA VARCHAR(3),
  NACIONALIDAD VARCHAR(3),
  VALOR_TOTAL_ACTOS_NORTE NUMERIC(18,3),
  DESCUENTOS_NORTE NUMERIC(18,3),
  VALOR_TOTAL_ACTOS_SUR NUMERIC(18,3),
  DESCUENTOS_SUR NUMERIC(18,3),
  VALOR_TOTAL_ACTOS_16 INTEGER,
  P_COL_13 INTEGER,
  P_COL_14 INTEGER,
  P_COL_15 INTEGER,
  P_COL_16 INTEGER,
  P_COL_17 INTEGER,
  P_COL_18 INTEGER,
  P_COL_19 INTEGER,
  P_COL_20 INTEGER,
  P_COL_21 INTEGER,
  IVA_ACREDITABLE_16 NUMERIC(18,2),
  P_COL_23 NUMERIC(18,2),
  P_COL_24 INTEGER,
  P_COL_25 INTEGER,
  P_COL_26 INTEGER,
  P_COL_27 INTEGER,
  P_COL_28 INTEGER,
  P_COL_29 INTEGER,
  P_COL_30 INTEGER,
  P_COL_31 INTEGER,
  P_COL_32 INTEGER,
  P_COL_33 INTEGER,
  P_COL_34 INTEGER,
  P_COL_35 INTEGER,
  P_COL_36 NUMERIC(18,2),
  P_COL_37 INTEGER,
  P_COL_38 NUMERIC(18,2),
  P_COL_39 INTEGER,
  P_COL_40 INTEGER,
  P_COL_41 INTEGER,
  P_COL_42 INTEGER,
  P_COL_43 INTEGER,
  P_COL_44 INTEGER,
  P_COL_45 INTEGER,
  P_COL_46 INTEGER,
  P_COL_47 INTEGER,
  IVA_RETENIDO NUMERIC(18,3),
  P_COL_49 INTEGER,
  P_COL_50 INTEGER,
  P_COL_51 INTEGER,
  NO_OBJETO_IVA_NACIONAL NUMERIC(18,3),
  P_COL_53 INTEGER,
  MANIFIESTO VARCHAR(2))
AS
/*
  Nombre: PROC_EXPORTAR_DIOT
  Descripcion: Renglones DIOT por proveedor del periodo P_MES/P_ANIO. El IVA identificado va a la
    columna 22; el IVA no identificado se reparte entre la 23 (IVA x P_FACTOR) y la 36 (diferencia),
    redondeado a 2 decimales. Agrupa por el COD_PROVEEDOR del borrador, que incluye las comisiones
    bancarias con el banco como proveedor. Incluye a los proveedores que son vendedores (codScript 8).
    De los renglones sin IVA: si el proveedor es no objeto de IVA (COD_CAT_IVA = V_CAT_IVA_NO_OBJETO),
    toda la base va a la columna 52; si no, la tasa 0% va a la 51 y el resto a la 50 (exento).
    Excluye los renglones cuyo articulo tiene ARTICULOS.OMITIR_EN_DIOT = 1: siguen en el borrador
    pero no suman a ninguna columna (si un proveedor solo tiene renglones omitidos, no sale).
    Los renglones con IVA de comprobantes de tipos con ES_CONSTRUCCION_DIOT = 1 (facturas de construccion)
    van aparte: la base a la columna 16 (entera) y el IVA a la 38 (2 decimales). No suman en las
    columnas 12, 22, 23 ni 36 y no se les aplica P_FACTOR. Sus renglones sin IVA van a la 50/51/52
    como los demas.
  Ultima modificacion: 2026-11-17 - apt-tarea-6831-diot-comprobante-construccion (columnas 16 y 38)
*/
DECLARE VARIABLE COD_PROVEEDOR INTEGER;
DECLARE VARIABLE V_TIPO_TERCERO VARCHAR(2);
DECLARE VARIABLE V_TIPO_OPERACION VARCHAR(2);
DECLARE VARIABLE V_RFC VARCHAR(30);
DECLARE VARIABLE V_NUM_ID_FISCAL VARCHAR(30);
DECLARE VARIABLE V_NOMBRE_EXTRANJERO VARCHAR(100);
DECLARE VARIABLE V_PAIS VARCHAR(3);
DECLARE VARIABLE V_EXPORTABLE SMALLINT;
DECLARE VARIABLE V_VALOR_ACTOS DECIMAL(18,3);
DECLARE VARIABLE V_IVA_IDENTIFICADO DECIMAL(18,3);
DECLARE VARIABLE V_IVA_NO_IDENTIFICADO DECIMAL(18,3);
DECLARE VARIABLE V_EXENTO DECIMAL(18,3);
DECLARE VARIABLE V_IVA_RETENIDO DECIMAL(18,3);
DECLARE VARIABLE V_TASA_0 DECIMAL(18,3);
DECLARE VARIABLE V_NO_GRAVADO DECIMAL(18,3);
DECLARE VARIABLE V_COD_CAT_IVA INTEGER;
DECLARE VARIABLE V_CAT_IVA_NO_OBJETO INTEGER;
DECLARE VARIABLE V_COL_22 INTEGER;
DECLARE VARIABLE V_BASE_CONSTRUCCION DECIMAL(18,3);
DECLARE VARIABLE V_IVA_CONSTRUCCION DECIMAL(18,3);
BEGIN
  /* Categoria de IVA 2 = No responsable (no objeto de IVA). Sus renglones sin IVA van enteros a la
     columna 52 (NO_OBJETO_IVA_NACIONAL). */
  V_CAT_IVA_NO_OBJETO = 2;

  IF (P_FACTOR IS NULL OR P_FACTOR < 0 OR P_FACTOR > 1) THEN
    EXCEPTION EX_DIOT_FACTOR_INVALIDO;

  FOR
    SELECT B.COD_PROVEEDOR,
      -- Renglones con IVA de comprobantes de construccion: fuera de 12/22/23/36 (van a 16 y 38)
      SUM(IIF(B.IMPORTE_IVA <> 0 AND B.ES_CONSTRUCCION_DIOT = 0, B.IMPORTE_BASE, 0)),
      SUM(IIF(B.IMPORTE_IVA <> 0 AND B.ES_CONSTRUCCION_DIOT = 0 AND B.TIPO_IVA IS DISTINCT FROM 'IVA NO IDENTIFICADO ACREDITABLE', B.IMPORTE_IVA, 0)),
      SUM(IIF(B.IMPORTE_IVA <> 0 AND B.ES_CONSTRUCCION_DIOT = 0 AND B.TIPO_IVA = 'IVA NO IDENTIFICADO ACREDITABLE', B.IMPORTE_IVA, 0)),
      SUM(IIF(B.IMPORTE_IVA <> 0, 0, B.IMPORTE_BASE)),
      -SUM(COALESCE(B.IMPORTE_RETENCION_IVA, 0)),
      SUM(IIF(B.IMPORTE_IVA <> 0, 0, COALESCE(B.IMPORTE_TASA_0, 0))),
      MAX(B.COD_CAT_IVA),
      SUM(IIF(B.IMPORTE_IVA <> 0 AND B.ES_CONSTRUCCION_DIOT = 1, B.IMPORTE_BASE, 0)),
      SUM(IIF(B.IMPORTE_IVA <> 0 AND B.ES_CONSTRUCCION_DIOT = 1, B.IMPORTE_IVA, 0))
    FROM PROC_EXPORTAR_DIOT_BORRADOR(:P_MES, :P_ANIO) B
    WHERE B.COD_PROVEEDOR IS NOT NULL
    -- Articulos marcados para no informar en la DIOT (los renglones sin articulo, como las comisiones, siguen)
    AND NOT EXISTS(SELECT 1 FROM ARTICULOS A
      WHERE A.COD_ARTICULO = B.ARTICULO
      AND A.OMITIR_EN_DIOT = 1)
    GROUP BY B.COD_PROVEEDOR
    INTO :COD_PROVEEDOR, :V_VALOR_ACTOS, :V_IVA_IDENTIFICADO, :V_IVA_NO_IDENTIFICADO, :V_EXENTO, :V_IVA_RETENIDO,
      :V_TASA_0, :V_COD_CAT_IVA, :V_BASE_CONSTRUCCION, :V_IVA_CONSTRUCCION
  DO
  BEGIN
    -- Reparto de la base sin IVA (V_EXENTO) segun la categoria de IVA del proveedor
    IF (V_COD_CAT_IVA = V_CAT_IVA_NO_OBJETO) THEN
    BEGIN
      -- No objeto: todo a la columna 52; 50 y 51 en 0
      V_NO_GRAVADO = COALESCE(V_EXENTO, 0);
      V_TASA_0 = 0;
      V_EXENTO = 0;
    END
    ELSE
    BEGIN
      -- Liquida IVA: tasa 0% a la 51 y el resto a la 50 (exento); 52 en 0
      V_NO_GRAVADO = 0;
      V_EXENTO = COALESCE(V_EXENTO, 0) - COALESCE(V_TASA_0, 0);
    END

    SELECT P_TIPO_TERCERO, P_TIPO_OPERACION, P_RFC, P_RFC, P.RAZON_SOCIAL,
           P_PAIS, P_EXPORTABLE
    FROM PRV_CLASIFICAR_TERCERO(:COD_PROVEEDOR) P
    INTO :V_TIPO_TERCERO, :V_TIPO_OPERACION, :V_RFC, :V_NUM_ID_FISCAL, :V_NOMBRE_EXTRANJERO,
         :V_PAIS, :V_EXPORTABLE;

    IF (V_EXPORTABLE = 1) THEN
    BEGIN
      SELECT P_COL_01, P_COL_02, P_COL_03, P_COL_04, P_COL_05,
             P_COL_06, P_COL_07, P_COL_08, P_COL_09, P_COL_10,
             P_COL_11, P_COL_12, P_COL_13, P_COL_14, P_COL_15,
             P_COL_16, P_COL_17, P_COL_18, P_COL_19, P_COL_20,
             P_COL_21, P_COL_22, P_COL_23, P_COL_24, P_COL_25,
             P_COL_26, P_COL_27, P_COL_28, P_COL_29, P_COL_30,
             P_COL_31, P_COL_32, P_COL_33, P_COL_34, P_COL_35,
             P_COL_36, P_COL_37, P_COL_38, P_COL_39, P_COL_40,
             P_COL_41, P_COL_42, P_COL_43, P_COL_44, P_COL_45,
             P_COL_46, P_COL_47, P_COL_48, P_COL_49, P_COL_50,
             P_COL_51, P_COL_52, P_COL_53, P_COL_54
      FROM PRV_FORMATEAR_RENGLON_DIOT(:V_TIPO_TERCERO, :V_TIPO_OPERACION, :V_RFC,
             :V_NUM_ID_FISCAL, :V_NOMBRE_EXTRANJERO, :V_PAIS, :V_VALOR_ACTOS, 0,
             :V_IVA_IDENTIFICADO, :V_EXENTO, :V_NO_GRAVADO, :V_IVA_RETENIDO)
      INTO :TIPO_TERCERO, :TIPO_OPERACION, :REGISTRO_FEDERAL_CONTRIBUYENTES, :NUMERO_FISCAL, :NOMBRE_EXTRANJERO,
           :PAIS_RESIDENCIA, :NACIONALIDAD, :VALOR_TOTAL_ACTOS_NORTE, :DESCUENTOS_NORTE, :VALOR_TOTAL_ACTOS_SUR,
           :DESCUENTOS_SUR, :VALOR_TOTAL_ACTOS_16, :P_COL_13, :P_COL_14, :P_COL_15,
           :P_COL_16, :P_COL_17, :P_COL_18, :P_COL_19, :P_COL_20,
           :P_COL_21, :V_COL_22, :P_COL_23, :P_COL_24, :P_COL_25,
           :P_COL_26, :P_COL_27, :P_COL_28, :P_COL_29, :P_COL_30,
           :P_COL_31, :P_COL_32, :P_COL_33, :P_COL_34, :P_COL_35,
           :P_COL_36, :P_COL_37, :P_COL_38, :P_COL_39, :P_COL_40,
           :P_COL_41, :P_COL_42, :P_COL_43, :P_COL_44, :P_COL_45,
           :P_COL_46, :P_COL_47, :IVA_RETENIDO, :P_COL_49, :P_COL_50,
           :P_COL_51, :NO_OBJETO_IVA_NACIONAL, :P_COL_53, :MANIFIESTO;

      -- Columna 51: tasa 0% (PRV_FORMATEAR_RENGLON_DIOT la devuelve fija en 0)
      P_COL_51 = CAST(TRUNC(COALESCE(V_TASA_0, 0)) AS INTEGER);

      -- Columnas 16 y 38: facturas de construccion (ES_CONSTRUCCION_DIOT = 1). PRV_FORMATEAR_RENGLON_DIOT las
      -- devuelve fijas en 0. La 16 entera, como la 12; la 38 con 2 decimales y sin factor.
      P_COL_16 = CAST(TRUNC(COALESCE(V_BASE_CONSTRUCCION, 0)) AS INTEGER);
      P_COL_38 = ROUND(COALESCE(V_IVA_CONSTRUCCION, 0), 2);

      -- Columnas 22, 23 y 36 con 2 decimales (la 22 de PRV_FORMATEAR_RENGLON_DIOT viene truncada a entero)
      IF (VALOR_TOTAL_ACTOS_16 > 0) THEN
      BEGIN
        IVA_ACREDITABLE_16 = ROUND(COALESCE(V_IVA_IDENTIFICADO, 0), 2);
        P_COL_23 = ROUND(COALESCE(V_IVA_NO_IDENTIFICADO, 0) * P_FACTOR, 2);
        P_COL_36 = ROUND(COALESCE(V_IVA_NO_IDENTIFICADO, 0), 2) - P_COL_23;
      END
      ELSE
      BEGIN
        IVA_ACREDITABLE_16 = 0;
        P_COL_23 = 0;
        P_COL_36 = 0;
      END

      SUSPEND;
    END
  END
END^

SET TERM ; ^
