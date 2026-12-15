-- Change: dm-crm-prospecciones-gerencia-equipo | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-03
/* =====================================================================================
   Change   : dm-crm-prospecciones-gerencia-equipo | Tarea JKmate #7105 | Destino: DESARROLLO
   Script 02: PRV_LIST_EQUIPOS_ALCANCE_VEND (NUEVO, privado: lo usan
   PROC_LIST_GERENCIAS_ALC_VEND y PROC_LIST_EQUIPOS_ALC_VEND).

   Inverso (despues de dropear los SPs de los scripts 03 y 04):
     DROP PROCEDURE PRV_LIST_EQUIPOS_ALCANCE_VEND;
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_LIST_EQUIPOS_ALCANCE_VEND (
    P_COD_VENDEDOR INTEGER)
RETURNS (
    COD_EQUIPO INTEGER,
    DESCRIPCION_EQUIPO VARCHAR(100),
    FECHA_BAJA DATE,
    COD_GERENCIA_VENTA INTEGER,
    DESCRIPCION_GERENCIA VARCHAR(100))
AS
/* -------------------------------------------------------------------------------------
   Nombre              : PRV_LIST_EQUIPOS_ALCANCE_VEND
   Descripcion         : Equipos que un vendedor puede ver en la descarga de prospecciones:
                         los que encabeza (COD_JEFE_EQUIPO) y todos los de las gerencias
                         donde es COD_VENDEDOR_GERENTE o COD_VENDEDOR_DIRECTOR. Incluye
                         equipos dados de baja y equipos sin gerencia.
                         MISMA REGLA que el WHERE de PROC_LIST_PROSPECCIONES_VEND (sobre
                         V_PROSPECTACION_MOVIL): si se cambia una, cambiar la otra.
   Precondiciones      : ninguna (con P_COD_VENDEDOR nulo no devuelve filas).
   Postcondiciones     : una fila por equipo, sin repetir. No modifica datos.
   Ultima modificacion : 2026-12-03 - dm-crm-prospecciones-gerencia-equipo (tarea #7105)
   ------------------------------------------------------------------------------------- */
BEGIN
    FOR
        SELECT E.COD_EQUIPO, TRIM(E.DESCRIPCION), E.FECHA_BAJA,
               E.COD_GERENCIA_VENTA, TRIM(G.DESCRIPCION)
        FROM EQUIPO_VENDEDORES E
        LEFT JOIN GERENCIAS_VENTAS G
            ON G.COD_GERENCIA_VENTA = E.COD_GERENCIA_VENTA
        WHERE E.COD_JEFE_EQUIPO = :P_COD_VENDEDOR
           OR G.COD_VENDEDOR_GERENTE = :P_COD_VENDEDOR
           OR G.COD_VENDEDOR_DIRECTOR = :P_COD_VENDEDOR
        INTO :COD_EQUIPO, :DESCRIPCION_EQUIPO, :FECHA_BAJA,
             :COD_GERENCIA_VENTA, :DESCRIPCION_GERENCIA
    DO
        SUSPEND;
END^

SET TERM ; ^
