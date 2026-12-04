-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
-- Change: apt-tarea-6953-form-correccion-iva-comprobantes | Tarea 6953 | Ticket 73822 | Task: 2.2
-- Crea PRV_DESGLOSE_RENG_PROV (nuevo, privado): desglose esperado de un renglón de comprobante de proveedor
-- según un artículo, con el motor JKMT_TOTAL_IMP_ART_PROV_INV. Única definición del cálculo para la corrección
-- de IVA (formulario reclasificar_art_comprobantes_proveedores) y para el cambio de artículo
-- (PRV_ALI_CAMBIO_ART_PROV pasa a ser un wrapper, script 04). Ver design.md D2.
-- Inverso: DROP PROCEDURE PRV_DESGLOSE_RENG_PROV;  (antes, restaurar el rollback de 04 y borrar 03)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_DESGLOSE_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN INTEGER,
    P_COD_ARTICULO VARCHAR(50)
)
RETURNS (
    COD_TIPO_ALICUOTA INTEGER,
    COD_ALICUOTA INTEGER,
    DESCRIPCION_ALICUOTA VARCHAR(60),
    ES_IVA SMALLINT,
    ES_PERCEPCION SMALLINT,
    IVA NUMERIC(18, 3),
    IMPUESTO NUMERIC(18, 3),
    EXENTO NUMERIC(18, 3),
    NO_GRAVADO NUMERIC(18, 3),
    PERCEPCION NUMERIC(18, 3),
    BASE NUMERIC(18, 3),
    NETO_RENG NUMERIC(18, 3),
    IVA_RENG NUMERIC(18, 3),
    EXENTO_RENG NUMERIC(18, 3),
    NO_GRAVADO_RENG NUMERIC(18, 3),
    IMPUESTO_RENG NUMERIC(18, 3),
    PERCEPCION_RENG NUMERIC(18, 3),
    CANT_ALICUOTAS INTEGER
)
AS
/*
  Nombre: PRV_DESGLOSE_RENG_PROV
  Descripción: desglose esperado del renglón (P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN) si su artículo fuera
    P_COD_ARTICULO. Base = TOTAL - PERCEPCION_IVA - PERCEPCION_IMPUESTO del renglón, repartida con
    JKMT_TOTAL_IMP_ART_PROV_INV(P_COD_ARTICULO, base, proveedor, fecha del comprobante). Una fila por fila
    del motor, con importes redondeados a 2, y en cada fila los totales del renglón resultante:
    IVA_RENG = suma de IVA de filas ES_IVA = 1; EXENTO_RENG / NO_GRAVADO_RENG = sumas redondeadas a 2;
    NETO_RENG = BASE - IVA_RENG - EXENTO_RENG - NO_GRAVADO_RENG (absorbe el redondeo, criterio de la
    tarea 6935); CANT_ALICUOTAS = filas con COD_ALICUOTA. No escribe nada.
  Precondiciones: el renglón existe. P_COD_ARTICULO existe.
  Postcondiciones: sin filas si BASE <= 0 o si el motor no devuelve nada.
  Última modificación: 2026-11-25 - creación (tarea 6953)
*/
DECLARE VARIABLE V_COD_PROVEEDOR INTEGER;
DECLARE VARIABLE V_FECHA         VARCHAR(12);
BEGIN
  SELECT C.COD_PROVEEDOR, CAST(C.FECHA AS VARCHAR(12)),
         D.TOTAL - COALESCE(D.PERCEPCION_IVA, 0) - COALESCE(D.PERCEPCION_IMPUESTO, 0)
  FROM COMPROBANTES_PROVEEDORES C
  INNER JOIN DET_COMPROBANTES_PROVEEDORES D
    ON D.COD_COMPROBANTE_PROVEEDOR = C.COD_COMPROBANTE_PROVEEDOR
  WHERE C.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_COD_PROVEEDOR, :V_FECHA, :BASE;

  IF (P_COD_ARTICULO IS NULL OR COALESCE(BASE, 0) <= 0) THEN
    EXIT;

  SELECT COALESCE(SUM(IIF(COALESCE(N.ES_IVA, 0) = 1, ROUND(COALESCE(N.IVA, 0), 2), 0)), 0),
         COALESCE(SUM(ROUND(COALESCE(N.IMPUESTO, 0), 2)), 0),
         ROUND(COALESCE(SUM(ROUND(COALESCE(N.EXENTO, 0), 2)), 0), 2),
         ROUND(COALESCE(SUM(ROUND(COALESCE(N.NO_GRAVADO, 0), 2)), 0), 2),
         COALESCE(SUM(ROUND(COALESCE(N.PERCEP_IVA, 0) + COALESCE(N.PERCEP_IMPUESTO, 0), 2)), 0),
         COUNT(N.COD_ALICUOTA)
  FROM JKMT_TOTAL_IMP_ART_PROV_INV(:P_COD_ARTICULO, :BASE, :V_COD_PROVEEDOR, :V_FECHA) N
  INTO :IVA_RENG, :IMPUESTO_RENG, :EXENTO_RENG, :NO_GRAVADO_RENG, :PERCEPCION_RENG, :CANT_ALICUOTAS;

  NETO_RENG = BASE - IVA_RENG - EXENTO_RENG - NO_GRAVADO_RENG;

  FOR SELECT N.COD_TIPO_ALICUOTA, N.COD_ALICUOTA, N.DESCRIPCION_ALICUOTA,
             COALESCE(N.ES_IVA, 0), COALESCE(N.ES_PERCEPCION, 0),
             ROUND(COALESCE(N.IVA, 0), 2), ROUND(COALESCE(N.IMPUESTO, 0), 2),
             ROUND(COALESCE(N.EXENTO, 0), 2), ROUND(COALESCE(N.NO_GRAVADO, 0), 2),
             ROUND(COALESCE(N.PERCEP_IVA, 0) + COALESCE(N.PERCEP_IMPUESTO, 0), 2)
      FROM JKMT_TOTAL_IMP_ART_PROV_INV(:P_COD_ARTICULO, :BASE, :V_COD_PROVEEDOR, :V_FECHA) N
      INTO :COD_TIPO_ALICUOTA, :COD_ALICUOTA, :DESCRIPCION_ALICUOTA,
           :ES_IVA, :ES_PERCEPCION,
           :IVA, :IMPUESTO,
           :EXENTO, :NO_GRAVADO,
           :PERCEPCION
  DO
    SUSPEND;
END^

SET TERM ; ^
