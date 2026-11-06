-- Change: dm-lista-creditos-grilla-contratos | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-05
-- Change: dm-lista-creditos-grilla-contratos | Task: 1.5 | Base: desarrollo
-- Ajuste de PROC_GET_CREDITOS_X_NRO_DOC: incluye contratos dados de baja y propuestas con creditos no activos.
-- COD_CREDITO: mayor credito activo de la propuesta; si no hay ninguno activo, el mayor de todos.
-- Respaldo: rollback/proc-get-creditos-x-nro-doc-incluir-inactivos-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_CREDITOS_X_NRO_DOC (
    NRO_DOCUMENTO VARCHAR(30)
)
RETURNS (
    COD_CREDITO INTEGER,
    COD_CLIENTE INTEGER,
    COD_CONTRATO INTEGER,
    PROPUESTA VARCHAR(50),
    DESCRIPCION VARCHAR(100),
    NOMBRE_TITULAR VARCHAR(100),
    ESTADO_CONT VARCHAR(100)
)
AS
/*
  Nombre: PROC_GET_CREDITOS_X_NRO_DOC
  Descripcion: Contratos del cliente (por NRO_DOCUMENTO) para el portal de autogestion
    abm/lista_creditos. Una fila por contrato (incluidos los dados de baja) de cada propuesta con
    algun credito del cliente (activo o no). PROPUESTA, DESCRIPCION y ESTADO_CONT salen de
    PROC_CONTRATOS_CLIENTES_PAR (ws contratosClientesPar). COD_CREDITO es el mayor credito activo
    del cliente en esa propuesta o, si no tiene ninguno activo, el mayor de todos.
  Ultima modificacion: 2026-11-05 - change dm-lista-creditos-grilla-contratos
*/
DECLARE VARIABLE V_COD_PROPUESTA INTEGER;
DECLARE VARIABLE V_MAX_ACTIVO INTEGER;
DECLARE VARIABLE V_MAX_TODOS INTEGER;
BEGIN
  COD_CLIENTE = NULL;

  SELECT FIRST 1 C.COD_CLIENTE, C.NOMBRE
  FROM CLIENTES C
  WHERE C.NRO_DOCUMENTO = :NRO_DOCUMENTO
  INTO :COD_CLIENTE, :NOMBRE_TITULAR;

  IF (COD_CLIENTE IS NULL) THEN
    EXIT;

  FOR
    SELECT C.COD_PROPUESTA,
      MAX(CASE WHEN COALESCE(C.ANULADO, 0) = 0 AND C.FECHA_BAJA IS NULL THEN C.COD_CREDITO END),
      MAX(C.COD_CREDITO)
    FROM CREDITOS C
    WHERE C.COD_CLIENTE = :COD_CLIENTE
    AND C.COD_PROPUESTA IS NOT NULL
    GROUP BY C.COD_PROPUESTA
    INTO :V_COD_PROPUESTA, :V_MAX_ACTIVO, :V_MAX_TODOS
  DO
  BEGIN
    COD_CREDITO = COALESCE(V_MAX_ACTIVO, V_MAX_TODOS);

    FOR
      SELECT DISTINCT W.COD_CONTRATO, W.PROPUESTA, W.DESCRIPCION, W.ESTADO_CONT
      FROM PROC_CONTRATOS_CLIENTES_PAR(NULL, :V_COD_PROPUESTA, -1) W
      INTO :COD_CONTRATO, :PROPUESTA, :DESCRIPCION, :ESTADO_CONT
    DO
      SUSPEND;
  END
END^

SET TERM ; ^
