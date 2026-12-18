-- MEDELLIN (Campos de Paz) - aplicar A MANO, primero en medellin-test y luego en produccion.
-- No lo ejecuta el agente. Antes: respaldar la version actual de Medellin (otras-bases/medellin-75336-01-rollback.sql).
-- Mismo contenido que pendientes/rg-75336-proc-ctrl-nro-compprov.sql (firma identica en Medellin).
-- Change: rg-ticket-75336-factura-proveedor-cai-limpiar-alicuotas | Ticket JKmate #75336
-- PROC_CTRL_NRO_COMPPROV: rama PRJ_COLOMBIA que rechaza un NRO_CAI ya usado en otra factura no
-- anulada del mismo proveedor. Misma firma; sin PRJ_COLOMBIA el comportamiento no cambia.
-- Respaldo previo: db-scripts/ordenescompra/rollback/rg-75336-proc-ctrl-nro-compprov-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_CTRL_NRO_COMPPROV (
    PCOD_PROVEEDOR INTEGER,
    PNRO_COMPROBANTE VARCHAR(20),
    PCOD_TIPO_COMPROBANTE INTEGER,
    PNRO_CAI VARCHAR(20)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE VARCHAR(150),
    COD_COMPROBANTE_PROVEEDOR INTEGER
)
AS
/*
  Nombre: PROC_CTRL_NRO_COMPPROV
  Descripcion: Valida el numero de un comprobante de proveedor antes de grabarlo: que no este
               cargado para el proveedor y, segun el pais, su formato. En Paraguay compara tambien
               el NRO_CAI; en Colombia rechaza un NRO_CAI (Nro. de timbrado) ya usado en otra
               factura no anulada del mismo proveedor.
  Ultima modificacion: 2026-12-18 - ticket 75336 (rg-ticket-75336-factura-proveedor-cai-limpiar-alicuotas)
*/
DECLARE VARIABLE PRJ_PARAGUAY SMALLINT;
DECLARE VARIABLE PRJ_ARGENTINA SMALLINT;
DECLARE VARIABLE PRJ_COLOMBIA SMALLINT;
DECLARE VARIABLE MASCARA_VALIDA VARCHAR(100);
DECLARE VARIABLE VALOR_INVALIDO VARCHAR(100);
DECLARE VARIABLE TIPO_COMPROBANTE VARCHAR(50);
DECLARE VARIABLE VAR_AUX VARCHAR(32000);
DECLARE VARIABLE NRO_CAI_NORM VARCHAR(20);
DECLARE VARIABLE NRO_INTERNO_CAI INTEGER;
BEGIN
  SELECT EXISTE
  FROM PROC_EXISTE_PRECOMPILADOR('PRJ_PARAGUAY')
  INTO :PRJ_PARAGUAY;

  SELECT EXISTE
  FROM PROC_EXISTE_PRECOMPILADOR('PRJ_ARGENTINA')
  INTO :PRJ_ARGENTINA;

  SELECT EXISTE
  FROM PROC_EXISTE_PRECOMPILADOR('PRJ_COLOMBIA')
  INTO :PRJ_COLOMBIA;

  SELECT T.TIPO_COMPROBANTE
  FROM TIPOS_COMPROBANTES T
  WHERE T.COD_TIPO_COMPROBANTE = :PCOD_TIPO_COMPROBANTE
  INTO :TIPO_COMPROBANTE;

  COD_COMPROBANTE_PROVEEDOR = NULL;
  RESULTADO = 0;

  -- Ticket 75336 (Colombia): el Nro. de timbrado (NRO_CAI) es el numero de la factura del
  -- proveedor y no puede repetirse en otra factura no anulada del mismo proveedor.
  NRO_CAI_NORM = UPPER(TRIM(COALESCE(:PNRO_CAI, '')));
  IF (:PRJ_COLOMBIA = 1 AND :NRO_CAI_NORM <> '' AND :TIPO_COMPROBANTE = 'Factura') THEN
  BEGIN
    SELECT FIRST 1 C.COD_COMPROBANTE_PROVEEDOR
    FROM COMPROBANTES_PROVEEDORES C
    INNER JOIN TIPOS_COMPROBANTES T ON T.COD_TIPO_COMPROBANTE = C.COD_TIPO_COMPROBANTE
    WHERE C.COD_PROVEEDOR = :PCOD_PROVEEDOR
      AND UPPER(TRIM(C.NRO_CAI)) = :NRO_CAI_NORM
      AND COALESCE(C.ANULADO, 0) = 0
      AND T.TIPO_COMPROBANTE = 'Factura'
    ORDER BY C.COD_COMPROBANTE_PROVEEDOR DESC
    INTO :NRO_INTERNO_CAI;

    IF (:NRO_INTERNO_CAI IS NOT NULL) THEN
    BEGIN
      COD_COMPROBANTE_PROVEEDOR = :NRO_INTERNO_CAI;
      MENSAJE = 'El Nro. de timbrado ' || :NRO_CAI_NORM ||
                ' ya fue usado en otra factura de este proveedor (Nro. interno ' ||
                :NRO_INTERNO_CAI || ')';
      SUSPEND;
      EXIT;
    END
  END

  IF (:PRJ_PARAGUAY = 1) THEN
  BEGIN
    IF (COALESCE(:PNRO_CAI,'') = '') THEN
      SELECT FIRST 1 COD_COMPROBANTE_PROVEEDOR
      FROM COMPROBANTES_PROVEEDORES
      WHERE COD_PROVEEDOR = :PCOD_PROVEEDOR
        AND NRO_COMPROBANTE = :PNRO_COMPROBANTE
        AND NRO_CAI IS NULL
      INTO :COD_COMPROBANTE_PROVEEDOR;
    ELSE
      SELECT FIRST 1 COD_COMPROBANTE_PROVEEDOR
      FROM COMPROBANTES_PROVEEDORES
      WHERE COD_PROVEEDOR = :PCOD_PROVEEDOR
        AND NRO_COMPROBANTE = :PNRO_COMPROBANTE
        AND NRO_CAI = :PNRO_CAI
      INTO :COD_COMPROBANTE_PROVEEDOR;
  END
  ELSE
  BEGIN
      SELECT FIRST 1 COD_COMPROBANTE_PROVEEDOR
      FROM COMPROBANTES_PROVEEDORES
      WHERE COD_PROVEEDOR = :PCOD_PROVEEDOR
        AND NRO_COMPROBANTE = :PNRO_COMPROBANTE
        AND COD_TIPO_COMPROBANTE = :PCOD_TIPO_COMPROBANTE
      INTO :COD_COMPROBANTE_PROVEEDOR;
  END

  IF (:COD_COMPROBANTE_PROVEEDOR IS NOT NULL) THEN
  BEGIN
    MENSAJE = 'Ya se ha cargado el comprobante de este Proveedor';
    SUSPEND;
    EXIT;
  END

  -- Valida formato
  IF (:PRJ_PARAGUAY = 1) THEN
  BEGIN
    MASCARA_VALIDA = '[[:DIGIT:]]{3}[-][[:DIGIT:]]{3}[-][[:DIGIT:]]{7}';
    VALOR_INVALIDO = '0000000|000-';
  END
  ELSE IF (:PRJ_ARGENTINA = 1) THEN
  BEGIN
    IF (:TIPO_COMPROBANTE IN ('Factura', 'Nota de crédito', 'Nota de débito')) THEN
    BEGIN
      MASCARA_VALIDA = '[ABC][-][[:DIGIT:]]{4}[-][[:DIGIT:]]{8}';
      VALOR_INVALIDO = '00000000|0000-';
    END
    ELSE
    BEGIN
      MASCARA_VALIDA = '[[:ALPHA:]][-][[:DIGIT:]]{4}[-][[:DIGIT:]]{8}';
    END
  END

  IF (:MASCARA_VALIDA IS NOT NULL AND :PNRO_COMPROBANTE NOT SIMILAR TO :MASCARA_VALIDA) THEN
  BEGIN
    MENSAJE = 'El comprobante no tiene un formato válido';
    SUSPEND;
    EXIT;
  END

  IF (:VALOR_INVALIDO CONTAINING :PNRO_COMPROBANTE) THEN
  BEGIN
    MENSAJE = 'El comprobante tiene un valor incorrecto';
    SUSPEND;
    EXIT;
  END

  IF (:VALOR_INVALIDO IS NOT NULL) THEN
  BEGIN
    FOR
      SELECT PART
      FROM SPLIT_STRING3(:VALOR_INVALIDO, '|')
      INTO :VAR_AUX
    DO
    BEGIN
      IF(:PNRO_COMPROBANTE CONTAINING :VAR_AUX) THEN
      BEGIN
        MENSAJE = 'El comprobante tiene un valor incorrecto';
        SUSPEND;
        EXIT;
      END
    END
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
