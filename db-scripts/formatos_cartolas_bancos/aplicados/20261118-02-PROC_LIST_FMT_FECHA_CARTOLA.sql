-- Change: dreg-formatos-cartola-abm-entendible | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 02 - PROC_LIST_FMT_FECHA_CARTOLA (nuevo)
-- Change: dreg-formatos-cartola-abm-entendible | Task: 1.3 | Base destino: DESARROLLO
-- Inverso: DROP PROCEDURE PROC_LIST_FMT_FECHA_CARTOLA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_FMT_FECHA_CARTOLA
RETURNS (
    CODIGO VARCHAR(3),
    DESCRIPCION VARCHAR(40)
)
AS
/*
  Nombre: PROC_LIST_FMT_FECHA_CARTOLA
  Descripción: Órdenes de fecha que admite DET_FORMATOS_CARTOLAS_BANCOS.FORMATO_FECHA (mismos valores
    que su CHECK), con un ejemplo de la fecha 5 de enero de 2026. Alimenta el combo FORMATO_FECHA de
    abm/formatos_cartolas_bancos.
  Última modificación: 2026-11-18 dreg - change dreg-formatos-cartola-abm-entendible: creación.
*/
BEGIN
  CODIGO = 'DMA'; DESCRIPCION = 'DMA · día/mes/año (05/01/2026)'; SUSPEND;
  CODIGO = 'DAM'; DESCRIPCION = 'DAM · día/año/mes (05/2026/01)'; SUSPEND;
  CODIGO = 'MDA'; DESCRIPCION = 'MDA · mes/día/año (01/05/2026)'; SUSPEND;
  CODIGO = 'MAD'; DESCRIPCION = 'MAD · mes/año/día (01/2026/05)'; SUSPEND;
  CODIGO = 'ADM'; DESCRIPCION = 'ADM · año/día/mes (2026/05/01)'; SUSPEND;
  CODIGO = 'AMD'; DESCRIPCION = 'AMD · año/mes/día (2026/01/05)'; SUSPEND;
END^

SET TERM ; ^
