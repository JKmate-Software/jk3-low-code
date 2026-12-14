-- Rollback de: db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/03-proc_get_tipos_venc_act_imp-largos.sql
-- Change: dm-ticket-74617-opcion-vencimientos-1-y-4 (Ticket JKmate #74617)
-- Estado previo de PROC_GET_TIPOS_VENC_ACT_IMP en DESARROLLO, extraido con extract_ddl (jk3-DESARROLLO) el 2026-12-11.
-- (Version del script 01, con TYPE OF COLUMN resuelto por extract_ddl a los largos de DESARROLLO.)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_TIPOS_VENC_ACT_IMP
RETURNS (
    COD_TIPO_VENCIMIENTO INTEGER,
    DESCRIPCION VARCHAR(50),
    TIPO_CONTRATO_SS VARCHAR(15)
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
