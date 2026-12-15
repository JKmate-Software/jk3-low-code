-- Change: fl-emision-chequera-vencimientos-datagrid | Task: 3.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-02
-- Change: fl-emision-chequera-vencimientos-datagrid | Task: 3.2 | Destino: DESARROLLO
-- Crea PROC_DEL_SEMI_FILTRO_COMP_VENC: descarta un lote de SEMI_FILTRO_COMPROBANTES_VENC despues de emitir.
-- Inverso: DROP PROCEDURE PROC_DEL_SEMI_FILTRO_COMP_VENC;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_DEL_SEMI_FILTRO_COMP_VENC (
  P_GENERADOR INTEGER
)
RETURNS (
  RESULTADO SMALLINT,
  MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_DEL_SEMI_FILTRO_COMP_VENC
  Descripcion: Borra el lote de vencimientos P_GENERADOR de SEMI_FILTRO_COMPROBANTES_VENC.
               Lo llama abm/EmisionChequera despues de PROC_GENCUPONES_EMITIRFECHA.
  Ultima modificacion: 2026-12-02
*/
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_GENERADOR IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el parámetro P_GENERADOR.';
    SUSPEND;
    EXIT;
  END

  DELETE FROM SEMI_FILTRO_COMPROBANTES_VENC S
  WHERE S.GENERADOR = :P_GENERADOR;

  SUSPEND;
END^

SET TERM ; ^
