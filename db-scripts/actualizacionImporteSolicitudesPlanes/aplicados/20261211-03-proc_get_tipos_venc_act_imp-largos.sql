-- Change: dm-ticket-74617-opcion-vencimientos-1-y-4 | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-11
-- Change: dm-ticket-74617-opcion-vencimientos-1-y-4
-- Ticket JKmate #74617 - Ajuste a formulario de renovaciones (PROTECCION PLENITUD)
-- Modifica PROC_GET_TIPOS_VENC_ACT_IMP (creado por el script 01): salidas con largos fijos en vez de TYPE OF COLUMN.
-- Motivo: al pasarlo a plenitud-test quedo con el largo de DESARROLLO (TIPO_CONTRATO_SS VARCHAR(15)) y alli la columna
--   es VARCHAR(35) ("Empresarial Individual" = 22) -> string right truncation. Largos fijos que entran en ambas bases.
-- Respaldo: rollback/03-proc_get_tipos_venc_act_imp-largos-rollback.sql
-- Destino: DESARROLLO (flujo db-scripts). En plenitud-test y Plenitud lo aplica el desarrollador a mano.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_TIPOS_VENC_ACT_IMP
RETURNS (
    COD_TIPO_VENCIMIENTO INTEGER,
    DESCRIPCION VARCHAR(50),
    TIPO_CONTRATO_SS VARCHAR(35)
)
AS
/*
  Nombre: PROC_GET_TIPOS_VENC_ACT_IMP
  Descripcion: Tipos de vencimiento para el filtro selectTiposVencimientos de
    abm/actualizacionImporteSolicitudesPlanes. Con PRJ_PLENITUD devuelve primero la opcion
    "Vencimientos 1 y 4" (COD_TIPO_VENCIMIENTO = -14) y despues todos los TIPOS_VENCIMIENTOS
    por descripcion, igual que PROC_GET_TIPOS_VENCIMIENTOS.
    -14 = valor que incluye los tipos de vencimiento 1 y 4; lo interpreta LLENAR_TABLA_TEMP_VAR_SS_JK3.
    Largos de salida fijos (no TYPE OF COLUMN): TIPO_CONTRATO_SS mide 15 en DESARROLLO y 35 en Plenitud,
    y la publicacion puede regenerar el DDL con los largos de la base de origen.
  Ultima modificacion: 2026-12-11 - ticket 74617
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
