-- Change: flcd-asociar-factura-ticket-interno | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-23
-- Rollback: db-scripts/detalleTicketInterno/rollback/20261023-alter-proc-get-usuarios-presupuestan-rollback.sql
--
-- Motivo: reutilizar esta misma llamada (ya ejecutada una vez en el onLoad de detalleTicketInterno)
-- para resolver también el permiso "puede facturar", en vez de agregar una segunda llamada al
-- webservice solo para ese chequeo (ver design.md, Decisión 1, del change
-- flcd-asociar-factura-ticket-interno). El SP pasa a devolver una fila por cada usuario que puede
-- presupuestar O facturar, con ambos flags -- el cliente ya filtra la respuesta por
-- _usuario.COD_USUARIO y ahora lee también PERMITE_FACTURAR de esa fila.
--
-- El nombre del procedure queda desactualizado respecto de lo que devuelve (no se renombra para no
-- romper otros consumidores -- ver tasks.md 2.3, chequear get_dependencies antes de aplicar).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_USUARIOS_PRESUPUESTAN
RETURNS (
    COD_USUARIO INTEGER,
    ALIAS VARCHAR(50),
    PUEDE_PRESUPUESTAR SMALLINT,
    PERMITE_FACTURAR SMALLINT
)
AS
BEGIN
  FOR
    SELECT COD_USUARIO, ALIAS, PUEDE_PRESUPUESTAR, PERMITE_FACTURAR
    FROM USUARIOS
    WHERE (PUEDE_PRESUPUESTAR = 1 OR PERMITE_FACTURAR = 1)
      AND (FECHA_BAJA IS NULL OR FECHA_BAJA >= 'TODAY')
    ORDER BY ALIAS
    INTO :COD_USUARIO, :ALIAS, :PUEDE_PRESUPUESTAR, :PERMITE_FACTURAR
  DO
    SUSPEND;
END
^

SET TERM ; ^
