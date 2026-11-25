-- Change: apt-tarea-6881-catalogo-articulos-filtros-impuestos | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-19
-- Change: apt-tarea-6881-catalogo-articulos-filtros-impuestos (Tarea JKmate #6881)
-- Objeto EXISTENTE modificado: PRV_GET_TIPOS_IMP_ARTICULO (destructivo: CREATE OR ALTER, cambia las salidas).
-- Rollback: db-scripts/catalogos_articulos/rollback/05-prv-get-tipos-imp-articulo-compra-venta-rollback.sql
-- Cambio: dos salidas, IMPUESTOS_COMPRAS (alicuota de compra) e IMPUESTOS_VENTAS (alicuota de venta), en lugar de
--   TIPOS_IMPUESTO. Unico consumidor: PROC_DATOS_ARTICULOS, que queda invalido hasta aplicar 06 (ejecutar seguidos).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_TIPOS_IMP_ARTICULO (
    P_COD_ARTICULO VARCHAR(50)
)
RETURNS (
    IMPUESTOS_COMPRAS VARCHAR(1000),
    IMPUESTOS_VENTAS VARCHAR(1000)
)
AS
/*
  Nombre: PRV_GET_TIPOS_IMP_ARTICULO
  Descripcion: Devuelve en dos textos las alicuotas de compra y de venta (ALICUOTAS.DESCRIPCION) de los
               tipos de impuesto del articulo (ARTICULOS_TIPOS_ALICUOTAS), separadas por ' / ' y ordenadas
               por COD_TIPO_ALICUOTA. Si un tipo no tiene alicuota de compra (o de venta), en ese texto va
               el nombre del tipo. NULL si el articulo no tiene tipos asociados. No selectable: se usa con
               EXECUTE PROCEDURE.
  Precondiciones: ninguna (P_COD_ARTICULO inexistente o NULL devuelve NULL).
  Postcondiciones: no modifica datos.
  Ultima modificacion: 2026-11-19
*/
DECLARE VARIABLE V_COMPRA VARCHAR(90);
DECLARE VARIABLE V_VENTA VARCHAR(90);
BEGIN
  IMPUESTOS_COMPRAS = NULL;
  IMPUESTOS_VENTAS = NULL;

  FOR
    SELECT COALESCE(TRIM(AC.DESCRIPCION), TRIM(TA.NOMBRE), 'Tipo ' || ATA.COD_TIPO_ALICUOTA),
           COALESCE(TRIM(AV.DESCRIPCION), TRIM(TA.NOMBRE), 'Tipo ' || ATA.COD_TIPO_ALICUOTA)
    FROM ARTICULOS_TIPOS_ALICUOTAS ATA
    INNER JOIN TIPOS_ALICUOTAS TA ON TA.COD_TIPO_ALICUOTA = ATA.COD_TIPO_ALICUOTA
    LEFT JOIN ALICUOTAS AC ON AC.COD_ALICUOTA = ATA.COD_ALICUOTA_COMPRA
    LEFT JOIN ALICUOTAS AV ON AV.COD_ALICUOTA = ATA.COD_ALICUOTA_VENTA
    WHERE ATA.COD_ARTICULO = :P_COD_ARTICULO
    ORDER BY ATA.COD_TIPO_ALICUOTA
    INTO :V_COMPRA, :V_VENTA
  DO
  BEGIN
    IMPUESTOS_COMPRAS = COALESCE(IMPUESTOS_COMPRAS || ' / ', '') || V_COMPRA;
    IMPUESTOS_VENTAS = COALESCE(IMPUESTOS_VENTAS || ' / ', '') || V_VENTA;
  END
END^

SET TERM ; ^
