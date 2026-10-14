-- Change OpenSpec: dm-crm-inicio-estadisticas-sin-datos-ficticios
-- Formulario: abm/crm_inicio (112335116)
-- Motivo: el SP devolvia valores fijos ficticios (4 / 14 / 'ORO'). Mientras no exista un calculo
--         real, los indicadores se devuelven en NULL; el formulario muestra un guion largo.
-- Firma (parametros y columnas de salida) sin cambios. Unico consumidor (JKMT_DONDE_SE_USA):
-- webservice PROC_GET_ESTADISTICAS_CRM -> abm/crm_inicio FORM_SCRIPTS.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_ESTADISTICAS_CRM (
    COD_USUARIO INTEGER,
    TIPO VARCHAR(20)
)
RETURNS (
    FECHA_ACTUAL VARCHAR(50),
    COTIZACIONES_X_CERRAR INTEGER,
    VALOR_COMISION NUMERIC(18, 2),
    CALIFICACION VARCHAR(50),
    VALOR_VENTA NUMERIC(18, 2),
    PORCENTAJE_PRESUPUESTO NUMERIC(18, 2),
    RANKING INTEGER,
    MORA NUMERIC(18, 2),
    DIAS_SIN_ACTIVIDAD INTEGER
)
AS
begin
  if(:TIPO = 'MES') then
  begin

  SELECT (DIA || ' ' ||   EXTRACT(DAY FROM CURRENT_DATE)) from JKMT_DIA(CURRENT_DATE) into :FECHA_ACTUAL ;
  -- Sin calculo real todavia: se devuelve NULL (antes: valores fijos 4 y CALIFICACION = 'ORO')
  COTIZACIONES_X_CERRAR = NULL;
  VALOR_COMISION = NULL;
  CALIFICACION = NULL;
  VALOR_VENTA  = NULL;
  PORCENTAJE_PRESUPUESTO = NULL;
  RANKING = NULL;
  MORA = NULL;
  DIAS_SIN_ACTIVIDAD = NULL;

  SUSPEND;
  end
  else if(:TIPO = 'ANIO') then
  begin

  SELECT (DIA || ' ' ||   EXTRACT(DAY FROM CURRENT_DATE)) from JKMT_DIA(CURRENT_DATE) into :FECHA_ACTUAL ;
  -- Sin calculo real todavia: se devuelve NULL (antes: valores fijos 14 / 4 y CALIFICACION = 'ORO')
  COTIZACIONES_X_CERRAR = NULL;
  VALOR_COMISION = NULL;
  CALIFICACION = NULL;
  VALOR_VENTA  = NULL;
  PORCENTAJE_PRESUPUESTO = NULL;
  RANKING = NULL;
  MORA = NULL;
  DIAS_SIN_ACTIVIDAD = NULL;

  SUSPEND;
  end
END^

SET TERM ; ^

/* ROLLBACK - cuerpo original (DESARROLLO, 30/09/2026), misma firma:
begin
  if(:TIPO = 'MES') then
  begin
  SELECT (DIA || ' ' ||   EXTRACT(DAY FROM CURRENT_DATE)) from JKMT_DIA(CURRENT_DATE) into :FECHA_ACTUAL ;
  COTIZACIONES_X_CERRAR = 4;
  VALOR_COMISION = 4;
  CALIFICACION ='ORO';
  VALOR_VENTA  = 4;
  PORCENTAJE_PRESUPUESTO = 4;
  RANKING = 4;
  MORA = 4;
  DIAS_SIN_ACTIVIDAD = 4;
  SUSPEND;
  end
  else if(:TIPO = 'ANIO') then
  begin
  SELECT (DIA || ' ' ||   EXTRACT(DAY FROM CURRENT_DATE)) from JKMT_DIA(CURRENT_DATE) into :FECHA_ACTUAL ;
  COTIZACIONES_X_CERRAR = 14;
  VALOR_COMISION = 14;
  CALIFICACION ='ORO';
  VALOR_VENTA  = 14;
  PORCENTAJE_PRESUPUESTO = 14;
  RANKING = 14;
  MORA = 14;
  DIAS_SIN_ACTIVIDAD = 4;
  SUSPEND;
  end
END
*/
