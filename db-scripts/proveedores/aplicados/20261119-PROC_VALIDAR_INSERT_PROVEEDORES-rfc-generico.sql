-- Change: apt-rfc-generico-extranjero-proveedores | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-19
-- Change: apt-rfc-generico-extranjero-proveedores | Task: 1.2 | Tarea JKmate #6883
-- Agrega XEXX010101000 (RFC generico para residentes en el extranjero) a los RFC genericos que pueden
-- repetirse. Misma firma; solo cambia la logica interna.
-- Rollback: db-scripts/proveedores/rollback/PROC_VALIDAR_INSERT_PROVEEDORES-rfc-generico-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_VALIDAR_INSERT_PROVEEDORES (
    TIPO_DOCUMENTO VARCHAR(6),
    NRO_DOCUMENTO VARCHAR(30),
    CUIT VARCHAR(30),
    COD_PROVEEDOR INTEGER
)
RETURNS (
    VALIDO SMALLINT
)
AS
/*
  Nombre: PROC_VALIDAR_INSERT_PROVEEDORES
  Descripcion: Valida que no exista otro proveedor con el mismo tipo y nro de documento o, si no se
               informa documento, con el mismo CUIT/RFC (VALIDO 1/0). Los RFC genericos
               XAXX010101000 y XEXX010101000 pueden repetirse.
  Ultima modificacion: 2026-11-19 - se agrega XEXX010101000 (Tarea JKmate #6883)
*/
DECLARE VARIABLE EXISTE SMALLINT;
BEGIN
  EXISTE = 0;
  VALIDO = 1;

  IF (:TIPO_DOCUMENTO IS NOT NULL AND :NRO_DOCUMENTO IS NOT NULL) THEN
  BEGIN
    SELECT FIRST 1 1
    FROM PROVEEDORES P
    WHERE P.TIPO_DOCUMENTO = :TIPO_DOCUMENTO
    AND P.NUMERO_DOCUMENTO = :NRO_DOCUMENTO
    AND P.COD_PROVEEDOR != COALESCE(:COD_PROVEEDOR, -1)
    INTO :EXISTE;

    IF (COALESCE(:EXISTE, 0) = 1) THEN
      VALIDO = 0;
  END
  ELSE IF (:CUIT IS NOT NULL AND :CUIT <> '') THEN
  BEGIN
    IF (:CUIT IN ('XAXX010101000', 'XEXX010101000')) THEN
    BEGIN
      -- RFC genericos (nacional y extranjero), pueden repetirse
      VALIDO = 1;
      SUSPEND;
      EXIT;
    END

    SELECT FIRST 1 1
    FROM PROVEEDORES P
    WHERE P.CUIT = :CUIT
    AND P.COD_PROVEEDOR != COALESCE(:COD_PROVEEDOR, -1)
    INTO :EXISTE;

    IF (COALESCE(:EXISTE, 0) = 1) THEN
      VALIDO = 0;
  END

  SUSPEND;
END^

SET TERM ; ^
