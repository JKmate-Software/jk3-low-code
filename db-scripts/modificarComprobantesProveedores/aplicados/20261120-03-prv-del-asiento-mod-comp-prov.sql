-- Change: apt-tarea-6892-centro-costo-div-cambio-art-comp-prov | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Objeto nuevo. Inverso: DROP PROCEDURE PRV_DEL_ASIENTO_MOD_COMP_PROV;
-- (antes, restaurar los SPs 10 y 12, que lo usan)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_DEL_ASIENTO_MOD_COMP_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER)
AS
/*
  Nombre: PRV_DEL_ASIENTO_MOD_COMP_PROV
  Descripción: borra el asiento de módulo sin contabilizar de un comprobante de proveedor, después
    de dividir un renglón o cambiarle el artículo (tarea JKmate 6892). Borra DET_ASIENTOS_MOD_COND
    (su FK a ASIENTOS_MODULOS es NO ACTION) y ASIENTOS_MODULOS; DET_ASIENTOS_MODULOS e
    IMPUTACIONES_DET_MOD se borran por cascada. No regenera ningún asiento.
  Precondiciones: el llamador verificó con PRV_GET_CONTAB_COMP_PROV que el comprobante no está
    contabilizado.
  Postcondiciones: el comprobante no tiene ASIENTOS_MODULOS con COD_ASIENTO_CONTABLE nulo. Nunca
    borra un asiento con COD_ASIENTO_CONTABLE cargado.
  Última modificación: 2026-11-20
*/
BEGIN
  DELETE FROM DET_ASIENTOS_MOD_COND C
  WHERE C.COD_ASIENTO IN (SELECT M.COD_ASIENTO FROM ASIENTOS_MODULOS M
                          WHERE M.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
                            AND M.COD_ASIENTO_CONTABLE IS NULL);

  DELETE FROM ASIENTOS_MODULOS M
  WHERE M.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND M.COD_ASIENTO_CONTABLE IS NULL;
END^

SET TERM ; ^
