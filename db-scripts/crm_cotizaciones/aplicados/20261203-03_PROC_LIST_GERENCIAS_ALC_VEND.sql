-- Change: dm-crm-prospecciones-gerencia-equipo | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-03
/* =====================================================================================
   Change   : dm-crm-prospecciones-gerencia-equipo | Tarea JKmate #7105 | Destino: DESARROLLO
   Script 03: PROC_LIST_GERENCIAS_ALC_VEND (NUEVO, publico: DATASET de SEL_GERENCIA_PROSP y
   webservice del mismo nombre en abm/crm_cotizaciones). Requiere el script 02.

   Inverso:
     DROP PROCEDURE PROC_LIST_GERENCIAS_ALC_VEND;
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_GERENCIAS_ALC_VEND (
    P_COD_VENDEDOR INTEGER)
RETURNS (
    COD_GERENCIA_VENTA INTEGER,
    DESCRIPCION VARCHAR(100))
AS
/* -------------------------------------------------------------------------------------
   Nombre              : PROC_LIST_GERENCIAS_ALC_VEND
   Descripcion         : Gerencias de los equipos que el vendedor puede ver
                         (PRV_LIST_EQUIPOS_ALCANCE_VEND), por descripcion. Si algun equipo
                         del alcance no tiene gerencia, agrega al final 0 / 'Sin gerencia'.
                         Listado de solo lectura: sin vendedor devuelve cero filas. La opcion
                         'Todas' (-1) la agrega el DATASET del control.
   Ultima modificacion : 2026-12-03 - dm-crm-prospecciones-gerencia-equipo (tarea #7105)
   ------------------------------------------------------------------------------------- */
BEGIN
    FOR
        SELECT A.COD_GERENCIA_VENTA, MAX(A.DESCRIPCION_GERENCIA)
        FROM PRV_LIST_EQUIPOS_ALCANCE_VEND(:P_COD_VENDEDOR) A
        WHERE A.COD_GERENCIA_VENTA IS NOT NULL
        GROUP BY A.COD_GERENCIA_VENTA
        ORDER BY 2
        INTO :COD_GERENCIA_VENTA, :DESCRIPCION
    DO
        SUSPEND;

    IF (EXISTS (SELECT 1
                FROM PRV_LIST_EQUIPOS_ALCANCE_VEND(:P_COD_VENDEDOR) A
                WHERE A.COD_GERENCIA_VENTA IS NULL)) THEN
    BEGIN
        COD_GERENCIA_VENTA = 0;
        DESCRIPCION = 'Sin gerencia';
        SUSPEND;
    END
END^

SET TERM ; ^
