/*
  Change:   rg-ticket-74155-presentaciones-facturas (Ticket JKmate #74155)
  Destino:  DESARROLLO
  Tipo:     CREATE nuevo (no destructivo)
  Inverso:  DROP PROCEDURE PROC_GET_ENTIDADES_PRES_FACT;
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_ENTIDADES_PRES_FACT
RETURNS (
  COD_CLIENTE INTEGER,
  COD_ENTIDAD INTEGER,
  NOMBRE VARCHAR(100)
)
AS
/*
  Nombre:               PROC_GET_ENTIDADES_PRES_FACT
  Descripción:          Entidades (convenios/obras sociales) que son clientes, para el combo del
                        formulario Presentaciones de Facturas. Devuelve COD_CLIENTE (clave usada
                        por PROC_GET_FACTURAS_A_PRESENTAR y PROC_INS_PRESENTACION_FACT) y
                        COD_ENTIDAD. Equivale a la consulta de escritorio
                        (CLIENTES INNER JOIN ENTIDADES ORDER BY NOMBRE).
  Última modificación:  2026-11-12 - Ticket 74155
*/
BEGIN
  FOR
    SELECT CL.COD_CLIENTE, E.COD_ENTIDAD, CL.NOMBRE
    FROM CLIENTES CL
    INNER JOIN ENTIDADES E ON E.COD_CLIENTE = CL.COD_CLIENTE
    ORDER BY CL.NOMBRE
    INTO :COD_CLIENTE, :COD_ENTIDAD, :NOMBRE
  DO
    SUSPEND;
END^

SET TERM ; ^
