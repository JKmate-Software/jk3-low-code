-- Change: fl-ticket-75734-representantes-vigentes | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-14
-- Change: fl-ticket-75734-representantes-vigentes | Tarea JKmate #7241 | Ticket JKmate #75734
-- Objeto: PROC_GET_VENDEDORES_FUN (existente; misma firma, solo cambia el WHERE)
-- Destructivo: CREATE OR ALTER de un SP existente. Respaldo previo en
--   db-scripts/llamada_dat_per/rollback/proc-get-vendedores-fun-vigentes-rollback.sql
-- Consumidores (JKMT_DONDE_SE_USA): llamada_dat_per, funeraria_dat_per, funeraria_datos_generales,
--   funeraria_art, llamada_art, prospectos (via DATASET y webservice Get_Vendedores_Fun).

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
/*
  Nombre: PROC_GET_VENDEDORES_FUN
  Descripcion: Devuelve los vendedores de funeraria vigentes (ES_VENDEDOR_FUNERARIA = 1 y sin
               fecha de baja, o con fecha de baja igual o posterior a hoy), ordenados por nombre.
               Lo usan los combos de representante/vendedor del modulo Funeraria.
  Ultima modificacion: 2026-12-14 - fl-ticket-75734-representantes-vigentes: se excluyen los
               vendedores dados de baja (mismo criterio que PROC_GET_VENDEDORES_ACT).
*/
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
        AND (V.FECHA_BAJA_ACTIVIDAD IS NULL OR V.FECHA_BAJA_ACTIVIDAD >= CURRENT_DATE)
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
