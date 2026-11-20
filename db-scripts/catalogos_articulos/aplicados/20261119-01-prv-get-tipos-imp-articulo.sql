-- Change: apt-tarea-6881-catalogo-articulos-filtros-impuestos | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-19
-- Change: apt-tarea-6881-catalogo-articulos-filtros-impuestos (Tarea JKmate #6881)
-- Objeto NUEVO: PRV_GET_TIPOS_IMP_ARTICULO.
-- Inverso (deshacer): DROP PROCEDURE PRV_GET_TIPOS_IMP_ARTICULO;
--   (antes, volver PROC_DATOS_ARTICULOS a su versión de rollback/, que no lo usa)
-- Ejecutar ANTES de 02-proc-datos-articulos.sql.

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
  Descripcion: Devuelve en un solo texto los tipos de impuesto del articulo (ARTICULOS_TIPOS_ALICUOTAS),
               con formato '<tipo>: <alicuota de venta>' separados por ' / ', ordenados por
               COD_TIPO_ALICUOTA. Si el tipo no tiene alicuota de venta, va solo el nombre del tipo.
               NULL si el articulo no tiene tipos asociados. No selectable: se usa con EXECUTE PROCEDURE.
  Precondiciones: ninguna (P_COD_ARTICULO inexistente o NULL devuelve NULL).
  Postcondiciones: no modifica datos.
  Ultima modificacion: 2026-11-19
*/
DECLARE VARIABLE V_TEXTO VARCHAR(90);
BEGIN
  TIPOS_IMPUESTO = NULL;

  FOR
    SELECT COALESCE(TRIM(TA.NOMBRE), 'Tipo ' || ATA.COD_TIPO_ALICUOTA)
           || COALESCE(': ' || TRIM(AV.DESCRIPCION), '')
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
