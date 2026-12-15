-- Change: rg-articulos-bienes-uso-nif-empleado-residual | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-26
-- Change: rg-articulos-bienes-uso-nif-empleado-residual | Task: 1.2 | Tarea D-6392 / Ticket #74907
-- SP nuevo (no existe en DESARROLLO al proponer): CREATE OR ALTER no pisa nada existente.
-- Inverso: DROP PROCEDURE PROC_GET_CONFIG_BIENES_USO;  (antes, dar de baja el webservice homonimo)
-- Correr despues de alta-macros-bienes-uso.sql (sin las macros igual funciona: devuelve los defaults).

SET TERM ^ ;

/*
  Nombre: PROC_GET_CONFIG_BIENES_USO
  Descripcion: Configuracion de la agrupacion "Bienes de uso" del ABM Articulos (abm/articulos).
               Devuelve una fila con:
                 USA_NIF             1 si la base usa Normas Internacionales (macro BUUSANIF; 1 si la
                                     macro no existe o es NULL).
                 PORC_VALOR_RESIDUAL porcentaje de valor residual (macro BUPORCRES; NULL si no existe,
                                     es NULL o es 0).
                 VALOR_RESIDUAL      P_PRECIO_COMPRA * PORC_VALOR_RESIDUAL / 100 redondeado a 2
                                     decimales; NULL si no hay porcentaje o no se informa precio.
               Solo lectura: no lleva el contrato RESULTADO/MENSAJE_ERROR.
  Ultima modificacion: 2026-10-26 - Tarea D-6392 (ticket #74907)
*/
CREATE OR ALTER PROCEDURE PROC_GET_CONFIG_BIENES_USO (
    P_PRECIO_COMPRA DECIMAL(18,3)
)
RETURNS (
    USA_NIF SMALLINT,
    PORC_VALOR_RESIDUAL DECIMAL(18,3),
    VALOR_RESIDUAL DECIMAL(18,3)
)
AS
BEGIN
  USA_NIF = NULL;
  PORC_VALOR_RESIDUAL = NULL;
  VALOR_RESIDUAL = NULL;

  SELECT FIRST 1 VALOR_BOOLEANO
  FROM PROC_GET_CONFIG_GENERAL_X_MACRO('BUUSANIF')
  INTO :USA_NIF;

  IF (USA_NIF IS NULL) THEN
    USA_NIF = 1;

  SELECT FIRST 1 VALOR_NUMERICO
  FROM PROC_GET_CONFIG_GENERAL_X_MACRO('BUPORCRES')
  INTO :PORC_VALOR_RESIDUAL;

  IF (COALESCE(PORC_VALOR_RESIDUAL, 0) <= 0) THEN
    PORC_VALOR_RESIDUAL = NULL;

  IF (PORC_VALOR_RESIDUAL IS NOT NULL AND P_PRECIO_COMPRA IS NOT NULL) THEN
    VALOR_RESIDUAL = ROUND(P_PRECIO_COMPRA * PORC_VALOR_RESIDUAL / 100, 2);

  SUSPEND;
END^

SET TERM ; ^
