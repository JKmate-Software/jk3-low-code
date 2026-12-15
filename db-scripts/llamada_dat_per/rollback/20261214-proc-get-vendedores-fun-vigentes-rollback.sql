-- Rollback de: db-scripts/llamada_dat_per/pendientes/proc-get-vendedores-fun-vigentes.sql
-- Change: fl-ticket-75734-representantes-vigentes | Task: 1.1
-- Estado previo de PROC_GET_VENDEDORES_FUN en DESARROLLO, extraido el 2026-12-14:
-- firma de extract_ddl (jk3-PLENITEST), OBSERVACIONES segun RDB$PROCEDURE_PARAMETERS
-- (BLOB SUB_TYPE 0 SEGMENT SIZE 80) y cuerpo de RDB$PROCEDURE_SOURCE (sin cambios).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_VENDEDORES_FUN
RETURNS (
    COD_VENDEDOR INTEGER,
    COD_CATEGORIA INTEGER,
    COD_EMPLEADO INTEGER,
    COD_ENTIDAD INTEGER,
    COD_ESTADO INTEGER,
    COD_EQUIPO INTEGER,
    COD_CUENTA_TRANSITORIA INTEGER,
    NOMBRE VARCHAR(50),
    LEGAJO INTEGER,
    FECHA_INICIO_ACTIVIDAD DATE,
    OBSERVACIONES BLOB SUB_TYPE 0 SEGMENT SIZE 80,
    PORCENTAJE_COMISION NUMERIC(13, 3),
    LEG VARCHAR(20),
    COD_PROVEEDOR INTEGER,
    COD_TIPO_COMPROBANTE_FAC INTEGER,
    COD_CONCEPTO_COMPRA INTEGER,
    COD_TIPO_COMPROBANTE_NCR INTEGER,
    COD_CONDICION_PAGO INTEGER,
    COD_RECEPTOR INTEGER,
    CLAVE VARCHAR(20),
    FECHA_BAJA_ACTIVIDAD VARCHAR(18),
    EMAIL VARCHAR(100),
    COD_TABULACION INTEGER,
    ES_VENDEDOR_FUNERARIA SMALLINT
)
AS
BEGIN
  FOR
      SELECT
              V.COD_VENDEDOR             ,
              V.COD_CATEGORIA            ,
              V.COD_EMPLEADO             ,
              V.COD_ENTIDAD              ,
              V.COD_ESTADO               ,
              V.COD_EQUIPO               ,
              V.COD_CUENTA_TRANSITORIA   ,
              V.NOMBRE                   ,
              V.LEGAJO                   ,
              V.FECHA_INICIO_ACTIVIDAD   ,
              V.OBSERVACIONES            ,
              V.PORCENTAJE_COMISION      ,
              V.LEG                      ,
              V.COD_PROVEEDOR            ,
              V.COD_TIPO_COMPROBANTE_FAC ,
              V.COD_CONCEPTO_COMPRA      ,
              V.COD_TIPO_COMPROBANTE_NCR ,
              V.COD_CONDICION_PAGO       ,
              V.COD_RECEPTOR             ,
              V.CLAVE                    ,
              V.FECHA_BAJA_ACTIVIDAD     ,
              V.EMAIL                    ,
              V.COD_TABULACION           ,
              V.ES_VENDEDOR_FUNERARIA
      FROM VENDEDOR V
      WHERE V.ES_VENDEDOR_FUNERARIA = 1
      ORDER BY V.NOMBRE
      INTO
              :COD_VENDEDOR             ,
              :COD_CATEGORIA            ,
              :COD_EMPLEADO             ,
              :COD_ENTIDAD              ,
              :COD_ESTADO               ,
              :COD_EQUIPO               ,
              :COD_CUENTA_TRANSITORIA   ,
              :NOMBRE                   ,
              :LEGAJO                   ,
              :FECHA_INICIO_ACTIVIDAD   ,
              :OBSERVACIONES            ,
              :PORCENTAJE_COMISION      ,
              :LEG                      ,
              :COD_PROVEEDOR            ,
              :COD_TIPO_COMPROBANTE_FAC ,
              :COD_CONCEPTO_COMPRA      ,
              :COD_TIPO_COMPROBANTE_NCR ,
              :COD_CONDICION_PAGO       ,
              :COD_RECEPTOR             ,
              :CLAVE                    ,
              :FECHA_BAJA_ACTIVIDAD     ,
              :EMAIL                    ,
              :COD_TABULACION           ,
              :ES_VENDEDOR_FUNERARIA

  DO
  BEGIN
     SUSPEND;
  END
END^

SET TERM ; ^
