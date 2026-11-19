-- Change: apt-tarea-6854-dividir-renglon-comp-prov | Task: 1.7 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_LIST_COMP_PROV_X_NRO;
-- (borrar antes el browser BROW_PROC_LIST_COMP_PROV_X_NRO, que lo usa)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_COMP_PROV_X_NRO (
    P_NRO_COMPROBANTE VARCHAR(15))
RETURNS (
    COD_COMPROBANTE_PROVEEDOR INTEGER,
    NRO_COMPROBANTE           VARCHAR(15),
    RAZON_SOCIAL              VARCHAR(200),
    TIPO_COMPROBANTE          VARCHAR(100),
    FECHA                     DATE,
    TOTAL                     NUMERIC(18,3))
AS
/*
  Nombre: PROC_LIST_COMP_PROV_X_NRO
  Descripción: lista comprobantes de proveedor no anulados cuyo número contiene P_NRO_COMPROBANTE
    (sin filtro si viene vacío), para el browser de búsqueda del formulario
    modificarComprobantesProveedores (tarea JKmate 6854). Hasta 200 filas, de la más reciente a la
    más antigua.
  Última modificación: 2026-11-18
*/
BEGIN
  IF (TRIM(COALESCE(P_NRO_COMPROBANTE, '')) = '') THEN
    P_NRO_COMPROBANTE = NULL;
  ELSE
    P_NRO_COMPROBANTE = TRIM(P_NRO_COMPROBANTE);

  FOR SELECT FIRST 200 CP.COD_COMPROBANTE_PROVEEDOR, CP.NRO_COMPROBANTE, P.RAZON_SOCIAL,
             TC.DESCRIPCION, CP.FECHA, CP.TOTAL
      FROM COMPROBANTES_PROVEEDORES CP
      LEFT JOIN PROVEEDORES P ON P.COD_PROVEEDOR = CP.COD_PROVEEDOR
      LEFT JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = CP.COD_TIPO_COMPROBANTE
      WHERE COALESCE(CP.ANULADO, 0) = 0
        AND (:P_NRO_COMPROBANTE IS NULL OR CP.NRO_COMPROBANTE CONTAINING :P_NRO_COMPROBANTE)
      ORDER BY CP.FECHA DESC, CP.COD_COMPROBANTE_PROVEEDOR DESC
      INTO :COD_COMPROBANTE_PROVEEDOR, :NRO_COMPROBANTE, :RAZON_SOCIAL,
           :TIPO_COMPROBANTE, :FECHA, :TOTAL
  DO
    SUSPEND;
END^

SET TERM ; ^
