-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      PRV_GET_NRO_TENTATIVO_TAL (procedure NUEVO, privado; design D5)
  Inverso:     DROP PROCEDURE PRV_GET_NRO_TENTATIVO_TAL;
               (despues de borrar PROC_UPD_SEMI_DEV_SALDOS_FAV)
  Base ISO8859_1: sin literales acentuados.
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_NRO_TENTATIVO_TAL (
    P_COD_TALONARIO INTEGER
)
RETURNS (
    NRO_COMPROBANTE VARCHAR(15)
)
AS
/*
  Nombre: PRV_GET_NRO_TENTATIVO_TAL
  Descripcion: Numero que va a tener el proximo comprobante del talonario, SIN consumirlo.
    - Numeracion manual: PROC_GET_PROX_NRO_COMPROB_GEN (MAX + 1 sobre COMPROBANTES, sin efectos).
    - Numeracion automatica (NUMERACION_AUTOMATICA = 1 y GENERADOR): valor actual del generador + 1,
      leido con GEN_ID(<generador>, 0). Si ese numero ya existe en COMPROBANTES, MAX + 1, igual
      que hace PROC_GET_PROX_NRO_COMPROB_GEN al consumirlo.
    PROC_GRABAR_MOV_FONDOS_JK3 consume el numero despues: el numero de la SEMI_ coincide con el
    real y NUMEROS_EMITIR queda bien.
  Precondiciones: el talonario existe (lo valida el llamador).
  Postcondiciones: no modifica nada.
  Ultima modificacion: 2026-12-07
*/
DECLARE VARIABLE LETRA VARCHAR(4);
DECLARE VARIABLE PUNTO_VENTA INTEGER;
DECLARE VARIABLE NUMERACION_AUT INTEGER;
DECLARE VARIABLE GENERADOR VARCHAR(50);
DECLARE VARIABLE NRO BIGINT;
DECLARE VARIABLE EXISTE SMALLINT;
BEGIN
  SELECT TRIM(T.LETRA), T.PUNTO_VENTA, COALESCE(T.NUMERACION_AUTOMATICA, 0), TRIM(T.GENERADOR)
  FROM TALONARIOS T
  WHERE T.COD_TALONARIO = :P_COD_TALONARIO
  INTO :LETRA, :PUNTO_VENTA, :NUMERACION_AUT, :GENERADOR;

  IF (:NUMERACION_AUT = 1 AND COALESCE(:GENERADOR, '') <> '') THEN
  BEGIN
    EXECUTE STATEMENT 'SELECT GEN_ID(' || :GENERADOR || ', 0) + 1 FROM RDB$DATABASE'
    INTO :NRO;

    NRO_COMPROBANTE = :LETRA || '-' || LPAD(:PUNTO_VENTA, 4, '0') || '-' || LPAD(:NRO, 8, '0');

    EXISTE = 0;
    SELECT 1
    FROM COMPROBANTES C
    WHERE C.COD_TALONARIO = :P_COD_TALONARIO AND C.NRO_COMPROBANTE = :NRO_COMPROBANTE
    INTO :EXISTE;

    IF (:EXISTE = 1) THEN
    BEGIN
      SELECT MAX(CAST(SUBSTRING(C.NRO_COMPROBANTE FROM 8 FOR 8) AS INTEGER)) + 1
      FROM COMPROBANTES C
      WHERE C.COD_TALONARIO = :P_COD_TALONARIO
      INTO :NRO;

      NRO_COMPROBANTE = :LETRA || '-' || LPAD(:PUNTO_VENTA, 4, '0') || '-' || LPAD(:NRO, 8, '0');
    END
  END
  ELSE
  BEGIN
    SELECT P.NRO_COMPROBANTE
    FROM PROC_GET_PROX_NRO_COMPROB_GEN(:P_COD_TALONARIO) P
    INTO :NRO_COMPROBANTE;
  END

  SUSPEND;
END^

SET TERM ; ^
