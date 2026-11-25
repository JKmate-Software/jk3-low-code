-- Change: apt-tarea-6892-centro-costo-div-cambio-art-comp-prov | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Objeto nuevo. Inverso: DROP PROCEDURE PRV_GET_CONTAB_COMP_PROV;
-- (antes, restaurar los SPs 04, 06, 07, 08, 10, 11 y 12, que lo usan)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_CONTAB_COMP_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER)
RETURNS (
    ES_CONTABILIZADO SMALLINT)
AS
/*
  Nombre: PRV_GET_CONTAB_COMP_PROV
  Descripción: indica si un comprobante de proveedor está contabilizado: tiene al menos una fila en
    ASIENTOS_MODULOS con COD_ASIENTO_CONTABLE no nulo (tarea JKmate 6892). Sin ASIENTOS_MODULOS, o
    con todas sus filas sin COD_ASIENTO_CONTABLE, no está contabilizado.
  Precondiciones: ninguna (un comprobante inexistente devuelve 0).
  Postcondiciones: devuelve una sola fila con ES_CONTABILIZADO 1 o 0. No escribe nada.
  Última modificación: 2026-11-20
*/
BEGIN
  ES_CONTABILIZADO = 0;
  IF (EXISTS (SELECT 1 FROM ASIENTOS_MODULOS M
              WHERE M.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
                AND M.COD_ASIENTO_CONTABLE IS NOT NULL)) THEN
    ES_CONTABILIZADO = 1;
  SUSPEND;
END^

SET TERM ; ^
