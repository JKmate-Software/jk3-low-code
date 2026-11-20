-- Change: apt-tarea-6881-catalogo-articulos-filtros-impuestos | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-19
-- Change: apt-tarea-6881-catalogo-articulos-filtros-impuestos (Tarea JKmate #6881)
-- Objeto EXISTENTE modificado: PRV_GET_TIPOS_IMP_ARTICULO (destructivo: CREATE OR ALTER).
-- Rollback: db-scripts/catalogos_articulos/rollback/03-prv-get-tipos-imp-articulo-rollback.sql
-- Cambio: devuelve solo la alicuota de venta ("IVA 16%") en vez de "<tipo>: <alicuota>" ("IVA  16%: IVA 16%").
--   Misma firma (P_COD_ARTICULO -> TIPOS_IMPUESTO); unico consumidor: PROC_DATOS_ARTICULOS.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_TIPOS_IMP_ARTICULO (
    P_COD_ARTICULO VARCHAR(50)
)
RETURNS (
    TIPOS_IMPUESTO VARCHAR(1000)
)
AS
/*
  Nombre: PRV_GET_TIPOS_IMP_ARTICULO
  Descripcion: Devuelve en un solo texto las alicuotas de venta (ALICUOTAS.DESCRIPCION) de los tipos de
               impuesto del articulo (ARTICULOS_TIPOS_ALICUOTAS), separadas por ' / ', ordenadas por
               COD_TIPO_ALICUOTA. Si el tipo no tiene alicuota de venta, va el nombre del tipo.
               NULL si el articulo no tiene tipos asociados. No selectable: se usa con EXECUTE PROCEDURE.
  Precondiciones: ninguna (P_COD_ARTICULO inexistente o NULL devuelve NULL).
  Postcondiciones: no modifica datos.
  Ultima modificacion: 2026-11-19
*/
DECLARE VARIABLE V_TEXTO VARCHAR(90);
BEGIN
  TIPOS_IMPUESTO = NULL;

  FOR
    SELECT COALESCE(TRIM(AV.DESCRIPCION), TRIM(TA.NOMBRE), 'Tipo ' || ATA.COD_TIPO_ALICUOTA)
    FROM ARTICULOS_TIPOS_ALICUOTAS ATA
    INNER JOIN TIPOS_ALICUOTAS TA ON TA.COD_TIPO_ALICUOTA = ATA.COD_TIPO_ALICUOTA
    LEFT JOIN ALICUOTAS AV ON AV.COD_ALICUOTA = ATA.COD_ALICUOTA_VENTA
    WHERE ATA.COD_ARTICULO = :P_COD_ARTICULO
    ORDER BY ATA.COD_TIPO_ALICUOTA
    INTO :V_TEXTO
  DO
  BEGIN
    TIPOS_IMPUESTO = COALESCE(TIPOS_IMPUESTO || ' / ', '') || V_TEXTO;
  END
END^

SET TERM ; ^
