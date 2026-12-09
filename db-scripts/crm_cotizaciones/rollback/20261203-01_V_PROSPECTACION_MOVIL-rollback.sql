-- ROLLBACK de pendientes/01_V_PROSPECTACION_MOVIL.sql (change dm-crm-prospecciones-gerencia-equipo, tarea 1.1)
-- Estado vigente en DESARROLLO al 2026-12-03: 24 columnas (verificado en RDB$RELATION_FIELDS), igual a
-- aplicados/20261125-01_V_PROSPECTACION_MOVIL.sql. Se usa ese texto porque extract_ddl omite la lista de columnas.
-- Antes de restaurar: PROC_LIST_PROSPECCIONES_VEND ya restaurado (no usa las columnas nuevas).

/* =====================================================================================
   Change   : dm-crm-cotizaciones-prospecciones-csv | Tarea JKmate #6941 | Destino: DESARROLLO
   Script 01: V_PROSPECTACION_MOVIL (NUEVA en DESARROLLO y en los clientes que no la tienen;
   en Jardines Paraguay ya existe y este CREATE OR ALTER la altera al migrarse).

   - Conserva nombre y orden de las 19 columnas de la vista de Jardines Paraguay.
   - NOMBRE_PROSPECTO / EMAIL: si la prospeccion no tiene COD_PROSPECTO, salen de CLIENTES
     (por COD_CLIENTE_FIREBIRD). Para las que tienen prospecto, igual que antes.
   - DOMICILIO: si no tiene prospecto y PM.DOMICILIO esta vacio, sale de DOMICILIOS del
     cliente. En el resto de los casos, PM.DOMICILIO como antes.
   - Agrega al final: FECHA_HORA, COD_VENDEDOR, COD_EQUIPO, COD_JEFE_EQUIPO, COD_CLIENTE.
   - Una fila por PROSPECTACION_MOVIL (todos los JOIN son LEFT, como la original).

   Estado previo en Jardines Paraguay: rollback/V_PROSPECTACION_MOVIL-paraguay-rollback.sql

   Inverso (DESARROLLO, donde la vista no existia):
     DROP VIEW V_PROSPECTACION_MOVIL;
   (antes, PROC_LIST_PROSPECCIONES_VEND depende de la vista: dropear primero el SP)
   ===================================================================================== */

CREATE OR ALTER VIEW V_PROSPECTACION_MOVIL (
    COD_PROSPECTACION_MOVIL,
    FECHA_HORA_AGENDA,
    CATEGORIA_MENSAJE,
    RESULTADO_RECLAMO,
    MENSAJE,
    NRO_DOCUMENTO,
    NOMBRE_PROSPECTO,
    EMAIL,
    FECHA_NACIMIENTO,
    EDAD,
    DOMICILIO,
    TELEFONO,
    TELEFONO_MOVIL,
    COD_PROSPECTO,
    NOMBRE_VENDEDOR,
    EQUIPO_VENDEDOR,
    CATEGORIA_VENDEDOR,
    GERENCIA_VENTA,
    SUCURSAL,
    FECHA_HORA,
    COD_VENDEDOR,
    COD_EQUIPO,
    COD_JEFE_EQUIPO,
    COD_CLIENTE
) AS
SELECT
    PM.COD_PROSPECTACION_MOVIL,
    PM.FECHA_HORA_AGENDA,
    CA.CATEGORIA,
    R.DESCRIPCION,
    PM.MENSAJE,
    PM.NRO_DOCUMENTO,
    COALESCE(P.NOMBRE, CL.NOMBRE),
    COALESCE(P.EMAIL, CL.EMAIL),
    PM.FECHA_NACIMIENTO,
    P.EDAD,
    CASE
        WHEN CL.COD_CLIENTE IS NOT NULL AND COALESCE(TRIM(PM.DOMICILIO), '') = '' THEN DC.DIRECCION
        ELSE PM.DOMICILIO
    END,
    PM.TELEFONO,
    PM.TELEFONO_MOVIL,
    P.COD_PROSPECTO,
    V.NOMBRE,
    EQ.DESCRIPCION,
    CV.CATEGORIA,
    GR.DESCRIPCION,
    S.NOMBRE,
    PM.FECHA_HORA,
    PM.COD_VENDEDOR,
    V.COD_EQUIPO,
    EQ.COD_JEFE_EQUIPO,
    PM.COD_CLIENTE_FIREBIRD
FROM PROSPECTACION_MOVIL PM
LEFT JOIN VENDEDOR V
    ON V.COD_VENDEDOR = PM.COD_VENDEDOR
LEFT JOIN PROSPECTOS P
    ON P.COD_PROSPECTO = PM.COD_PROSPECTO
LEFT JOIN CLIENTES CL
    ON CL.COD_CLIENTE = PM.COD_CLIENTE_FIREBIRD
   AND COALESCE(PM.COD_PROSPECTO, 0) = 0
LEFT JOIN DOMICILIOS DC
    ON DC.COD_DOMICILIO = CL.COD_DOMICILIO
LEFT JOIN EQUIPO_VENDEDORES EQ
    ON EQ.COD_EQUIPO = V.COD_EQUIPO
LEFT JOIN CAT_MENSAJE CA
    ON CA.COD_CATEGORIA_MENSAJE = PM.COD_CATEGORIA_MENSAJE
LEFT JOIN RESULTADOS_RECLAMOS R
    ON R.COD_RESULTADO_RECLAMO = PM.COD_RESULTADO_RECLAMO
LEFT JOIN SUCURSALES S
    ON S.COD_SUCURSAL = EQ.COD_SUCURSAL
LEFT JOIN CAT_VENDEDORES CV
    ON CV.COD_CAT_VENDEDOR = V.COD_CATEGORIA
LEFT JOIN GERENCIAS_VENTAS GR
    ON GR.COD_GERENCIA_VENTA = EQ.COD_GERENCIA_VENTA;
