-- Colapsa las 7 consultas secuenciales de PROC_GET_RECAUDACION_SERV_SEP en 2, agrupando con
-- SUM(CASE WHEN ...) las que compartían la misma tabla/scope:
--   1) una pasada sobre COMPROBANTES (sin filtro de fecha) para FACTURADO_MES, DIRECTO_MES,
--      DIRECTO_DIA y PENDIENTE_NO_FINANCIADO. No se filtra por fecha porque PENDIENTE_NO_FINANCIADO
--      igual necesita recorrer todo el historial (no hay índice que lo acote por COD_CREDITO/
--      PENDIENTE), así que separar el query mensual solo duplicaba la evaluación del EXISTS para
--      las filas del mes (una vez en el scan acotado por fecha, otra en el scan completo).
--      El filtro de SERVICIO_SEPELIO_ENTIDADES se escribe como JOIN (contra un DISTINCT de la
--      tabla, que tiene filas repetidas por COD_TALONARIO/NRO_COMPROBANTE) en vez de EXISTS:
--      SSE tiene solo ~1.800 filas (729 comprobantes distintos) contra ~254K de COMPROBANTES, y
--      un EXISTS correlacionado hacía que el motor recorriera TODO COMPROBANTES fila por fila en
--      vez de arrancar desde la tabla chica y buscar por PK (profiling: 254.314 reads no indexados
--      en COMPROBANTES que no eran el piso inevitable, sino la forma de la consulta).
--   2) igual que en (1), se arranca desde SSE (chica) -> COMPROBANTES (por PK) -> CUOTAS (por
--      COD_CREDITO, columna líder de PK_CUOTAS). La versión anterior agrupaba TODAS las cuotas
--      del sistema por COD_CREDITO antes de filtrar por funeraria (287.998 reads indexados, el
--      cuello de botella que quedó tras el fix de (1)); como cada comprobante tiene a lo sumo un
--      COD_CREDITO, el JOIN no duplica filas y ya no hace falta el GROUP BY intermedio.
-- Requiere los índices de indices-recaudacion-serv-sep.sql para que el EXISTS deje de ser full scan.
--
-- FIX de lógica en V_PENDIENTE_FINANCIADO: antes se calculaba como C.TOTAL - cuotas pagadas,
-- asumiendo que las cuotas vigentes de un crédito siempre reconcilian exactamente con
-- COMPROBANTES.TOTAL. Se detectaron créditos (ej. 16603, 16671) donde TOTAL está en 0 o mal
-- cargado pero las cuotas tienen el monto real, lo que generaba ~7,3M de subestimación de deuda.
-- Ahora se suma directo CU.TOTAL de las cuotas no pagadas (ANULADO=0, sin FECHA_PAGO ni
-- FECHA_RENDICION), igual que ya se hacía para TOTAL_COBRADO_MES/DIA vía cuotas.
CREATE OR ALTER PROCEDURE PROC_GET_RECAUDACION_SERV_SEP (
    P_FECHA_REFERENCIA DATE
)
RETURNS (
    TOTAL_FACTURADO_MES NUMERIC(18, 3),
    TOTAL_COBRADO_MES NUMERIC(18, 3),
    TOTAL_COBRADO_DIA NUMERIC(18, 3),
    TOTAL_PENDIENTE_COBRO NUMERIC(18, 3)
)
AS
DECLARE VARIABLE V_PRIMER_DIA_MES DATE;
DECLARE VARIABLE V_PRIMER_DIA_MES_SIG DATE;
DECLARE VARIABLE V_COBRADO_DIRECTO_MES DECIMAL(18, 3);
DECLARE VARIABLE V_COBRADO_CUOTAS_MES DECIMAL(18, 3);
DECLARE VARIABLE V_COBRADO_DIRECTO_DIA DECIMAL(18, 3);
DECLARE VARIABLE V_COBRADO_CUOTAS_DIA DECIMAL(18, 3);
DECLARE VARIABLE V_PENDIENTE_NO_FINANCIADO DECIMAL(18, 3);
DECLARE VARIABLE V_PENDIENTE_FINANCIADO DECIMAL(18, 3);
BEGIN
  V_PRIMER_DIA_MES = CAST(EXTRACT(YEAR FROM :P_FECHA_REFERENCIA) || '-' || EXTRACT(MONTH FROM :P_FECHA_REFERENCIA) || '-01' AS DATE);
  V_PRIMER_DIA_MES_SIG = DATEADD(MONTH, 1, :V_PRIMER_DIA_MES);

  SELECT
      SUM(CASE WHEN C.FECHA >= :V_PRIMER_DIA_MES AND C.FECHA < :V_PRIMER_DIA_MES_SIG THEN C.TOTAL ELSE 0 END),
      SUM(CASE WHEN C.FECHA >= :V_PRIMER_DIA_MES AND C.FECHA < :V_PRIMER_DIA_MES_SIG AND C.COD_CREDITO IS NULL AND C.PENDIENTE = 0 THEN C.TOTAL ELSE 0 END),
      SUM(CASE WHEN C.FECHA = :P_FECHA_REFERENCIA AND C.COD_CREDITO IS NULL AND C.PENDIENTE = 0 THEN C.TOTAL ELSE 0 END),
      SUM(CASE WHEN C.COD_CREDITO IS NULL AND C.PENDIENTE = 1 THEN C.TOTAL ELSE 0 END)
  FROM (SELECT DISTINCT COD_TALONARIO, NRO_COMPROBANTE FROM SERVICIO_SEPELIO_ENTIDADES) SSE
  JOIN COMPROBANTES C ON C.COD_TALONARIO = SSE.COD_TALONARIO AND C.NRO_COMPROBANTE = SSE.NRO_COMPROBANTE
  WHERE C.ANULADO = 0
  INTO :TOTAL_FACTURADO_MES, :V_COBRADO_DIRECTO_MES, :V_COBRADO_DIRECTO_DIA, :V_PENDIENTE_NO_FINANCIADO;

  SELECT
      SUM(CASE WHEN CU.FECHA_PAGO >= :V_PRIMER_DIA_MES AND CU.FECHA_PAGO < :V_PRIMER_DIA_MES_SIG THEN CU.TOTAL ELSE 0 END),
      SUM(CASE WHEN CU.FECHA_PAGO = :P_FECHA_REFERENCIA THEN CU.TOTAL ELSE 0 END),
      SUM(CASE WHEN CU.ANULADO = 0 AND CU.FECHA_PAGO IS NULL AND CU.FECHA_RENDICION IS NULL THEN CU.TOTAL ELSE 0 END)
  FROM (SELECT DISTINCT COD_TALONARIO, NRO_COMPROBANTE FROM SERVICIO_SEPELIO_ENTIDADES) SSE
  JOIN COMPROBANTES C ON C.COD_TALONARIO = SSE.COD_TALONARIO AND C.NRO_COMPROBANTE = SSE.NRO_COMPROBANTE
  JOIN CUOTAS CU ON CU.COD_CREDITO = C.COD_CREDITO
  WHERE C.ANULADO = 0
  INTO :V_COBRADO_CUOTAS_MES, :V_COBRADO_CUOTAS_DIA, :V_PENDIENTE_FINANCIADO;

  TOTAL_FACTURADO_MES = COALESCE(TOTAL_FACTURADO_MES, 0);
  TOTAL_COBRADO_MES = COALESCE(V_COBRADO_DIRECTO_MES, 0) + COALESCE(V_COBRADO_CUOTAS_MES, 0);
  TOTAL_COBRADO_DIA = COALESCE(V_COBRADO_DIRECTO_DIA, 0) + COALESCE(V_COBRADO_CUOTAS_DIA, 0);
  TOTAL_PENDIENTE_COBRO = COALESCE(V_PENDIENTE_NO_FINANCIADO, 0) + COALESCE(V_PENDIENTE_FINANCIADO, 0);

  SUSPEND;
END
