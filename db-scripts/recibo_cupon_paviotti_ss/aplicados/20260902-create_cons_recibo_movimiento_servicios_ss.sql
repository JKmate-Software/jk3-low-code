-- Change OpenSpec: recibo-paviotti-ss-procedures (Tarea JKmate #5887)
-- Nombre: CONS_RECIBO_MOV_SERVICIOS
-- Descripcion: Servicios adicionales de un contrato de Servicios Sociales
--   (CONFIG_CUOTA_PER_SERV_ADIC), agrupados por GRUPO de plan (GRUPO_PLANES_SERV_SOCIALES) con
--   descripcion "CODIGO_GRUPO_DESCRIPCION" (del propio grupo) e importe sumado, para la seccion
--   "Servicios" del cupon de cobranza Paviotti.
-- Ultima modificacion: 2026-09-02 (renombrado de CONS_RECIBO_MOVIMIENTO_SERVICIOS_SS -- excedia el
--   limite de 31 caracteres de Firebird 3 -- y corregida la logica de agrupamiento/descripcion para
--   que coincida exactamente con ReporteReciboPaviottiSS.pas: INNER JOIN a
--   GRUPO_PLANES_SERV_SOCIALES -no LEFT JOIN- y descripcion = CODIGO_GRUPO || '_' ||
--   G.DESCRIPCION -la del grupo, no la de PLAN_SERVICIOS_SOCIALES-, Tarea JKmate #5887)
-- Nota: sigue el prefijo CONS_RECIBO_MOV_* de la familia existente para este cupon (ver
--   nota de convencion en create_cons_recibo_movimiento_integrantes_ss.sql).
-- Nota: se filtra FECHA_BAJA IS NULL (servicio adicional vigente), igual que el .pas original.

CREATE OR ALTER PROCEDURE CONS_RECIBO_MOV_SERVICIOS (
    COD_CONFIGURACION INTEGER
)
RETURNS (
    DESCRIPCION VARCHAR(90),
    IMPORTE NUMERIC(18, 3),
    IMPORTE_FMT VARCHAR(50)
)
AS
DECLARE VARIABLE SEPARADOR_DECIMAL VARCHAR(1);
DECLARE VARIABLE SEPARADOR_MILES VARCHAR(1);
DECLARE VARIABLE CANT_DECIMALES INTEGER;
BEGIN
  SELECT P.SEPARADOR_DECIMAL, P.SEPARADOR_MILES, P.CANT_DECIMALES
  FROM FORMATO_IMPORTES_CON_SEP(0, 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL) P
  INTO :SEPARADOR_DECIMAL, :SEPARADOR_MILES, :CANT_DECIMALES;

  FOR
    SELECT COALESCE(G.CODIGO_GRUPO, '') || '_' || COALESCE(G.DESCRIPCION, ''), SUM(S.IMPORTE)
    FROM CONFIG_CUOTA_PER_SERV_ADIC S
    INNER JOIN PLAN_SERVICIOS_SOCIALES P ON P.COD_PLAN_SERVICIO_SOCIAL = S.COD_PLAN_SERVICIO_SOCIAL
    INNER JOIN GRUPO_PLANES_SERV_SOCIALES G ON G.COD_GRUPO_PLAN_SERV = P.COD_GRUPO_PLAN_SERV
    WHERE S.COD_CONFIGURACION = :COD_CONFIGURACION
      AND S.FECHA_BAJA IS NULL
    GROUP BY G.COD_GRUPO_PLAN_SERV, G.CODIGO_GRUPO, G.DESCRIPCION
    INTO :DESCRIPCION, :IMPORTE
  DO
  BEGIN
    SELECT F.SALIDA
    FROM FORMATO_IMPORTES_CON_SEP(:IMPORTE, 0, :SEPARADOR_DECIMAL, :SEPARADOR_MILES, :CANT_DECIMALES, 0, NULL, NULL, NULL) F
    INTO :IMPORTE_FMT;

    SUSPEND;
  END
END
