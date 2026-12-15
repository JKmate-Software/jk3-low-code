-- Change: dm-crm-prospecciones-gerencia-equipo | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-03
/* =====================================================================================
   Change   : dm-crm-prospecciones-gerencia-equipo | Tarea JKmate #7105 | Destino: DESARROLLO
   Script 04: PROC_LIST_EQUIPOS_ALC_VEND (NUEVO, publico: DATASET de SEL_EQUIPO_PROSP y
   webservice del mismo nombre en abm/crm_cotizaciones). Requiere el script 02.

   Inverso:
     DROP PROCEDURE PROC_LIST_EQUIPOS_ALC_VEND;
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_EQUIPOS_ALC_VEND (
    P_COD_VENDEDOR INTEGER,
    P_COD_GERENCIA INTEGER)
RETURNS (
    COD_EQUIPO INTEGER,
    DESCRIPCION VARCHAR(110))
AS
/* -------------------------------------------------------------------------------------
   Nombre              : PROC_LIST_EQUIPOS_ALC_VEND
   Descripcion         : Equipos que el vendedor puede ver (PRV_LIST_EQUIPOS_ALCANCE_VEND)
                         de la gerencia indicada: NULL o -1 = todas, 0 = sin gerencia,
                         > 0 = esa gerencia. Los dados de baja salen con ' (baja)' y despues
                         de los activos; cada grupo por descripcion. Listado de solo lectura.
                         La opcion 'Todos' (-1) la agrega el DATASET del control.
   Ultima modificacion : 2026-12-03 - dm-crm-prospecciones-gerencia-equipo (tarea #7105)
   ------------------------------------------------------------------------------------- */
BEGIN
    FOR
        SELECT A.COD_EQUIPO,
               IIF(A.FECHA_BAJA IS NULL, A.DESCRIPCION_EQUIPO, A.DESCRIPCION_EQUIPO || ' (baja)')
        FROM PRV_LIST_EQUIPOS_ALCANCE_VEND(:P_COD_VENDEDOR) A
        WHERE COALESCE(:P_COD_GERENCIA, -1) = -1
           OR (:P_COD_GERENCIA = 0 AND A.COD_GERENCIA_VENTA IS NULL)
           OR A.COD_GERENCIA_VENTA = :P_COD_GERENCIA
        ORDER BY IIF(A.FECHA_BAJA IS NULL, 0, 1), A.DESCRIPCION_EQUIPO
        INTO :COD_EQUIPO, :DESCRIPCION
    DO
        SUSPEND;
END^

SET TERM ; ^
