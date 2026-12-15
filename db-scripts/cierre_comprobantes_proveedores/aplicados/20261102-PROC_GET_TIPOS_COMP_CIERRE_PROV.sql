-- Change: pg-cierre-comprobantes-proveedores-filtros-cierre-multiple | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-02
-- Change: pg-cierre-comprobantes-proveedores-filtros-cierre-multiple | Task: 1.3 | Base: desarrollo
/*
  Nombre: PROC_GET_TIPOS_COMP_CIERRE_PROV
  Descripción: Lista los tipos de comprobante (TIPOS_COMPROBANTES.TIPO_COMPROBANTE) sin repetir,
    excluyendo Factura, Nota de crédito y Nota de débito. Es el DATASET del SELECT AJAX
    #tipoComprobante del formulario Cierre de comprobantes de Proveedores (100841196); reemplaza la
    consulta SQL directa que tenía el control. Solo lectura. No lleva el contrato
    RESULTADO/MENSAJE_ERROR: es un listado para un DATASET y no tiene casos de error.
  Última modificación: 2026-11-02 - change OpenSpec pg-cierre-comprobantes-proveedores-filtros-cierre-multiple (tarea JKmate #6570)
  Rollback: DROP PROCEDURE PROC_GET_TIPOS_COMP_CIERRE_PROV;
    (antes, volver #tipoComprobante (100842778) a SELECT con su DATASET anterior)
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_TIPOS_COMP_CIERRE_PROV
RETURNS (
    TIPO_COMPROBANTE VARCHAR(25)
)
AS
BEGIN
    FOR
        SELECT DISTINCT T.TIPO_COMPROBANTE
        FROM TIPOS_COMPROBANTES T
        WHERE T.TIPO_COMPROBANTE NOT IN ('Factura', 'Nota de crédito', 'Nota de débito')
        ORDER BY 1
        INTO :TIPO_COMPROBANTE
    DO
        SUSPEND;
END^

SET TERM ; ^
