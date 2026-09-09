-- Change OpenSpec: dm-ingreso-reclamo-cards-margen-icono
-- Formulario: abm/ingreso_reclamo (JK3-ADA/Forms/1002011566-ingreso_reclamo)
--
-- Agrega la columna ICONO (ya existente en CAT_MENSAJE, VARCHAR(300)) al SELECT/INTO/RETURNS de
-- PROC_GET_CAT_MEN_XORIXTIPXPADRE, para que las cards de subcategoría del asistente de reclamos
-- puedan mostrar su ícono (hoy resultados[i].ICONO llega undefined porque el procedure no lo trae).
--
-- Cambio puramente aditivo: mismos parámetros de entrada, ninguna columna existente se quita,
-- renombra ni cambia de tipo. Consumidores detectados con JKMT_DONDE_SE_USA (ver proposal.md del
-- change): abm/ingreso_reclamo (getSubCategoriasFormReclamos), abm/sac (ddlSubCateIni,
-- ddlSubCateAct), abm/turnos_asignar (ddlSubCat, ddlSubCatO) — todos riesgo BAJO.

CREATE OR ALTER PROCEDURE PROC_GET_CAT_MEN_XORIXTIPXPADRE (
    COD_ORIGEN_MENSAJE INTEGER,
    COD_TIPO_CATEGORIA_MSJ_INS INTEGER,
    COD_CAT_MENSAJE_PADRE_ING INTEGER
)
RETURNS (
    COD_CATEGORIA_MENSAJE INTEGER,
    CATEGORIA VARCHAR(50),
    COLOR VARCHAR(9),
    GENERA_RECLAMOS SMALLINT,
    INFORMA_CATEGORIA SMALLINT,
    INFORMA_COBRO SMALLINT,
    INFORMA_VENTA SMALLINT,
    GENERA_SEGUIMIENTO_VENDEDOR SMALLINT,
    SEGUIMIENTO_VENDEDOR SMALLINT,
    COD_CAT_MENSAJE_PADRE INTEGER,
    COD_TIPO_CATEGORIA_MENSAJE INTEGER,
    TIEMPO_HORAS_PROMEDIO INTEGER,
    TIEMPO_HORAS_PESIMISTA INTEGER,
    TIEMPO_HORAS_OPTIMISTA INTEGER,
    OBSERVACIONES BLOB,
    TIENE_HIJOS INTEGER,
    ES_AYUDA INTEGER,
    LINK_AYUDA VARCHAR(300),
    ICONO VARCHAR(300)
)
AS
BEGIN
  FOR
      SELECT C.COD_CATEGORIA_MENSAJE,
             C.CATEGORIA,
             C.COLOR,
             C.GENERA_RECLAMOS,
             C.INFORMA_CATEGORIA,
             C.INFORMA_COBRO,
             C.INFORMA_VENTA,
             C.GENERA_SEGUIMIENTO_VENDEDOR,
             C.SEGUIMIENTO_VENDEDOR,
             C.COD_CAT_MENSAJE_PADRE,
             C.COD_TIPO_CATEGORIA_MENSAJE,
             C.TIEMPO_HORAS_PROMEDIO,
             C.TIEMPO_HORAS_PESIMISTA,
             C.TIEMPO_HORAS_OPTIMISTA,
             C.OBSERVACIONES,
             C.ES_AYUDA,
             C.LINK_AYUDA,
             C.ICONO
      FROM CAT_MENSAJE C
      INNER JOIN CAT_MENSAJE_ORIGENES_MENSAJES CC ON CC.COD_CATEGORIA_MENSAJE  = C.COD_CATEGORIA_MENSAJE
      WHERE CC.COD_ORIGEN_MENSAJE = :COD_ORIGEN_MENSAJE
      AND C.COD_TIPO_CATEGORIA_MENSAJE = :COD_TIPO_CATEGORIA_MSJ_INS
      AND C.COD_CAT_MENSAJE_PADRE = :COD_CAT_MENSAJE_PADRE_ING
      INTO :COD_CATEGORIA_MENSAJE,
           :CATEGORIA,
           :COLOR,
           :GENERA_RECLAMOS,
           :INFORMA_CATEGORIA,
           :INFORMA_COBRO,
           :INFORMA_VENTA,
           :GENERA_SEGUIMIENTO_VENDEDOR,
           :SEGUIMIENTO_VENDEDOR,
           :COD_CAT_MENSAJE_PADRE,
           :COD_TIPO_CATEGORIA_MENSAJE,
           :TIEMPO_HORAS_PROMEDIO,
           :TIEMPO_HORAS_PESIMISTA,
           :TIEMPO_HORAS_OPTIMISTA,
           :OBSERVACIONES,
           :ES_AYUDA,
           :LINK_AYUDA,
           :ICONO
  DO
  BEGIN
      TIENE_HIJOS = 0;

      SELECT MAX(1)
      FROM CAT_MENSAJE C
      WHERE C.COD_CAT_MENSAJE_PADRE = :COD_CATEGORIA_MENSAJE
      INTO :TIENE_HIJOS;

      IF (:TIENE_HIJOS IS NULL) THEN
      BEGIN
        TIENE_HIJOS = 0;
      END

      SUSPEND;
  END
END
