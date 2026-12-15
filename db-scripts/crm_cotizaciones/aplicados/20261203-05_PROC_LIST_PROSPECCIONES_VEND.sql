-- Change: dm-crm-prospecciones-gerencia-equipo | Task: 2.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-03
/* =====================================================================================
   Change   : dm-crm-prospecciones-gerencia-equipo | Tarea JKmate #7105 | Destino: DESARROLLO
   Script 05: PROC_LIST_PROSPECCIONES_VEND (EXISTENTE: CREATE OR ALTER). Requiere el script 01.

   - Agrega AL FINAL los parametros P_COD_GERENCIA y P_COD_EQUIPO
     (NULL o -1 = todos; gerencia 0 = equipos sin gerencia).
   - Amplia el alcance: ademas de COD_VENDEDOR y COD_JEFE_EQUIPO, COD_VENDEDOR_GERENTE y
     COD_VENDEDOR_DIRECTOR. Los filtros van en AND con el alcance: un filtro ajeno da 0 filas.
   - Columnas de salida y orden sin cambios.
   - Unico consumidor (JKMT_DONDE_SE_USA): webservice PROC_LIST_PROSPECCIONES_VEND de
     abm/crm_cotizaciones; su SSQL y parametros se actualizan en el mismo change.

   Estado previo: rollback/PROC_LIST_PROSPECCIONES_VEND-rollback.sql (tarea 1.1).
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_PROSPECCIONES_VEND (
    P_COD_VENDEDOR INTEGER,
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE,
    P_COD_GERENCIA INTEGER,
    P_COD_EQUIPO INTEGER)
RETURNS (
    COD_PROSPECTACION_MOVIL TYPE OF COLUMN V_PROSPECTACION_MOVIL.COD_PROSPECTACION_MOVIL,
    FECHA_HORA TYPE OF COLUMN V_PROSPECTACION_MOVIL.FECHA_HORA,
    FECHA_HORA_AGENDA TYPE OF COLUMN V_PROSPECTACION_MOVIL.FECHA_HORA_AGENDA,
    CATEGORIA_MENSAJE TYPE OF COLUMN V_PROSPECTACION_MOVIL.CATEGORIA_MENSAJE,
    RESULTADO_RECLAMO TYPE OF COLUMN V_PROSPECTACION_MOVIL.RESULTADO_RECLAMO,
    MENSAJE TYPE OF COLUMN V_PROSPECTACION_MOVIL.MENSAJE,
    NRO_DOCUMENTO TYPE OF COLUMN V_PROSPECTACION_MOVIL.NRO_DOCUMENTO,
    NOMBRE_PROSPECTO TYPE OF COLUMN V_PROSPECTACION_MOVIL.NOMBRE_PROSPECTO,
    EMAIL TYPE OF COLUMN V_PROSPECTACION_MOVIL.EMAIL,
    FECHA_NACIMIENTO TYPE OF COLUMN V_PROSPECTACION_MOVIL.FECHA_NACIMIENTO,
    EDAD TYPE OF COLUMN V_PROSPECTACION_MOVIL.EDAD,
    DOMICILIO TYPE OF COLUMN V_PROSPECTACION_MOVIL.DOMICILIO,
    TELEFONO TYPE OF COLUMN V_PROSPECTACION_MOVIL.TELEFONO,
    TELEFONO_MOVIL TYPE OF COLUMN V_PROSPECTACION_MOVIL.TELEFONO_MOVIL,
    COD_PROSPECTO TYPE OF COLUMN V_PROSPECTACION_MOVIL.COD_PROSPECTO,
    COD_CLIENTE TYPE OF COLUMN V_PROSPECTACION_MOVIL.COD_CLIENTE,
    COD_VENDEDOR TYPE OF COLUMN V_PROSPECTACION_MOVIL.COD_VENDEDOR,
    NOMBRE_VENDEDOR TYPE OF COLUMN V_PROSPECTACION_MOVIL.NOMBRE_VENDEDOR,
    CATEGORIA_VENDEDOR TYPE OF COLUMN V_PROSPECTACION_MOVIL.CATEGORIA_VENDEDOR,
    EQUIPO_VENDEDOR TYPE OF COLUMN V_PROSPECTACION_MOVIL.EQUIPO_VENDEDOR,
    GERENCIA_VENTA TYPE OF COLUMN V_PROSPECTACION_MOVIL.GERENCIA_VENTA,
    SUCURSAL TYPE OF COLUMN V_PROSPECTACION_MOVIL.SUCURSAL)
AS
/* -------------------------------------------------------------------------------------
   Nombre              : PROC_LIST_PROSPECCIONES_VEND
   Descripcion         : Prospecciones en un rango de fechas dentro del alcance de un
                         vendedor: las propias y las de los vendedores de los equipos donde
                         es COD_JEFE_EQUIPO, o de las gerencias donde es COD_VENDEDOR_GERENTE
                         o COD_VENDEDOR_DIRECTOR. MISMA REGLA que
                         PRV_LIST_EQUIPOS_ALCANCE_VEND: si se cambia una, cambiar la otra.
                         Filtros opcionales sobre ese alcance: P_COD_GERENCIA (NULL o -1 =
                         todas, 0 = sin gerencia) y P_COD_EQUIPO (NULL o -1 = todos).
                         El rango incluye el dia P_FECHA_HASTA completo. Lee solo de
                         V_PROSPECTACION_MOVIL. Listado de solo lectura: sin vendedor o sin
                         fechas devuelve cero filas.
   Ultima modificacion : 2026-12-03 - dm-crm-prospecciones-gerencia-equipo (tarea #7105)
   ------------------------------------------------------------------------------------- */
BEGIN
    FOR
        SELECT
            V.COD_PROSPECTACION_MOVIL, V.FECHA_HORA, V.FECHA_HORA_AGENDA, V.CATEGORIA_MENSAJE,
            V.RESULTADO_RECLAMO, V.MENSAJE, V.NRO_DOCUMENTO, V.NOMBRE_PROSPECTO, V.EMAIL,
            V.FECHA_NACIMIENTO, V.EDAD, V.DOMICILIO, V.TELEFONO, V.TELEFONO_MOVIL,
            V.COD_PROSPECTO, V.COD_CLIENTE, V.COD_VENDEDOR, V.NOMBRE_VENDEDOR,
            V.CATEGORIA_VENDEDOR, V.EQUIPO_VENDEDOR, V.GERENCIA_VENTA, V.SUCURSAL
        FROM V_PROSPECTACION_MOVIL V
        WHERE V.FECHA_HORA >= :P_FECHA_DESDE
          AND V.FECHA_HORA < DATEADD(1 DAY TO :P_FECHA_HASTA)
          AND (V.COD_VENDEDOR = :P_COD_VENDEDOR
               OR V.COD_JEFE_EQUIPO = :P_COD_VENDEDOR
               OR V.COD_VENDEDOR_GERENTE = :P_COD_VENDEDOR
               OR V.COD_VENDEDOR_DIRECTOR = :P_COD_VENDEDOR)
          AND (COALESCE(:P_COD_GERENCIA, -1) = -1
               OR (:P_COD_GERENCIA = 0 AND V.COD_GERENCIA_VENTA IS NULL)
               OR V.COD_GERENCIA_VENTA = :P_COD_GERENCIA)
          AND (COALESCE(:P_COD_EQUIPO, -1) = -1
               OR V.COD_EQUIPO = :P_COD_EQUIPO)
        ORDER BY V.EQUIPO_VENDEDOR, V.NOMBRE_VENDEDOR, V.FECHA_HORA
        INTO
            :COD_PROSPECTACION_MOVIL, :FECHA_HORA, :FECHA_HORA_AGENDA, :CATEGORIA_MENSAJE,
            :RESULTADO_RECLAMO, :MENSAJE, :NRO_DOCUMENTO, :NOMBRE_PROSPECTO, :EMAIL,
            :FECHA_NACIMIENTO, :EDAD, :DOMICILIO, :TELEFONO, :TELEFONO_MOVIL,
            :COD_PROSPECTO, :COD_CLIENTE, :COD_VENDEDOR, :NOMBRE_VENDEDOR,
            :CATEGORIA_VENDEDOR, :EQUIPO_VENDEDOR, :GERENCIA_VENTA, :SUCURSAL
    DO
        SUSPEND;
END^

SET TERM ; ^
