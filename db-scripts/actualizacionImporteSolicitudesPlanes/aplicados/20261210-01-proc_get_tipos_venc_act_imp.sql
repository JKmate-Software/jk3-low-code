-- Change: dm-ticket-74617-opcion-vencimientos-1-y-4 | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-10
-- Change: dm-ticket-74617-opcion-vencimientos-1-y-4
-- Ticket JKmate #74617 - Ajuste a formulario de renovaciones (PROTECCION PLENITUD)
-- Objeto NUEVO (no existe en la base): no requiere rollback/.
-- Inverso: DROP PROCEDURE PROC_GET_TIPOS_VENC_ACT_IMP;
-- Destino: DESARROLLO (flujo db-scripts). En plenitud-test y Plenitud lo aplica el desarrollador a mano.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_TIPOS_VENC_ACT_IMP
RETURNS (
    COD_TIPO_VENCIMIENTO INTEGER,
    DESCRIPCION TYPE OF COLUMN TIPOS_VENCIMIENTOS.DESCRIPCION,
    TIPO_CONTRATO_SS TYPE OF COLUMN TIPOS_VENCIMIENTOS.TIPO_CONTRATO_SS
)
AS
/*
  Nombre: PROC_GET_TIPOS_VENC_ACT_IMP
  Descripcion: Tipos de vencimiento para el filtro selectTiposVencimientos de
    abm/actualizacionImporteSolicitudesPlanes. Con PRJ_PLENITUD devuelve primero la opcion
    "Vencimientos 1 y 4" (COD_TIPO_VENCIMIENTO = -14) y despues todos los TIPOS_VENCIMIENTOS
    por descripcion, igual que PROC_GET_TIPOS_VENCIMIENTOS.
    -14 = valor que incluye los tipos de vencimiento 1 y 4; lo interpreta LLENAR_TABLA_TEMP_VAR_SS_JK3.
  Ultima modificacion: 2026-12-10 - ticket 74617
*/
BEGIN
  IF (EXISTS (SELECT 1 FROM TABLA_PRECOMPILADORES T WHERE T.PRECOMPILADOR = 'PRJ_PLENITUD')) THEN
  BEGIN
    -- -14 = valor que incluye los tipos de vencimiento 1 y 4
    COD_TIPO_VENCIMIENTO = -14;
    DESCRIPCION = 'Vencimientos 1 y 4';
    TIPO_CONTRATO_SS = NULL;
    SUSPEND;
  END

  FOR
    SELECT T.COD_TIPO_VENCIMIENTO, T.DESCRIPCION, T.TIPO_CONTRATO_SS
    FROM TIPOS_VENCIMIENTOS T
    ORDER BY T.DESCRIPCION
    INTO :COD_TIPO_VENCIMIENTO, :DESCRIPCION, :TIPO_CONTRATO_SS
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
