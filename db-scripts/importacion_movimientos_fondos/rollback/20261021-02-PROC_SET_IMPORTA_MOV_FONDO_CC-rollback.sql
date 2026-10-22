-- Rollback de pendientes/02-PROC_SET_IMPORTA_MOV_FONDO_CC.sql
-- Change: ap-ticket-74402-importacion-mov-fondos-nro-y-reporte | Task: 1.2
-- Version previa de DESARROLLO (extract_ddl de jk3-DESARROLLO, 2026-10-21): 10 entradas, 2 salidas
-- (RESULTADO, MENSAJE_ERROR). Restaurarla devuelve el formulario a no mostrar totales al cargar.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_IMPORTA_MOV_FONDO_CC (
    FILTRO_ENTRA INTEGER,
    RUT_ENTRA VARCHAR(100),
    TIPO_PERSONA INTEGER,
    CODIGO_ENTRA VARCHAR(15),
    CONCEPTO_ENTRA VARCHAR(100),
    DEBE_ENTRA NUMERIC(12, 3),
    HABER_ENTRA NUMERIC(12, 3),
    COD_SUCURSAL_ENTRA INTEGER,
    COD_CENTRO_COSTO_ENTRA INTEGER,
    BASE_RETENCION DOUBLE PRECISION
)
RETURNS (
    RESULTADO INTEGER,
    MENSAJE_ERROR VARCHAR(400)
)
AS
BEGIN
  RESULTADO = -1;
  MENSAJE_ERROR = 'Ocurrió un error al intentar insertar los datos en la tabla SEMI_IMPORTA_MOV_FONDO_CC. ';

  IF (:COD_SUCURSAL_ENTRA = -1) THEN
    COD_SUCURSAL_ENTRA = NULL;

  IF (:COD_CENTRO_COSTO_ENTRA = -1) THEN
    COD_CENTRO_COSTO_ENTRA = NULL;

  IF (:TIPO_PERSONA < 0) THEN
    TIPO_PERSONA = NULL;

  IF (((:DEBE_ENTRA + :HABER_ENTRA) > 0) AND
     (TRIM(:CODIGO_ENTRA) <> ''))THEN
  BEGIN
    INSERT INTO SEMI_IMPORTA_MOV_FONDO_CC (
      FILTRO                        ,
      RUT                           ,
      TIPO_PERSONA                  ,
      CODIGO                        ,
      CONCEPTO                      ,
      DEBE                          ,
      HABER                         ,
      COD_SUCURSAL                  ,
      COD_CENTRO_COSTO              ,
      ITEM               , BASE_RETENCION
    )
    VALUES(
      :FILTRO_ENTRA              ,
      :RUT_ENTRA                 ,
      :TIPO_PERSONA              ,
      :CODIGO_ENTRA              ,
      :CONCEPTO_ENTRA            ,
      :DEBE_ENTRA                ,
      :HABER_ENTRA               ,
      :COD_SUCURSAL_ENTRA        ,
      :COD_CENTRO_COSTO_ENTRA    ,
      GEN_ID(GEN_ITEM_MOV_TEMP,1) , :BASE_RETENCION
    );
  END

  RESULTADO = 1;
  MENSAJE_ERROR = '';
  SUSPEND;
END^

SET TERM ; ^
