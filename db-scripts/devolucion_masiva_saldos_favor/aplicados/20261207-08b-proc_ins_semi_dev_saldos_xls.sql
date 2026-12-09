-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      PROC_INS_SEMI_DEV_SALDOS_XLS (CORRECCION de 08, ya aplicado; design D2)
  Motivo:      el patron [0-9]{1,9} rechazaba movimientos de 10 digitos (p. ej. 1075048974 en
               DESARROLLO). Acepta hasta 10 digitos y MOV/CLI pasan a BIGINT para que un valor
               mayor a INTEGER no rompa el CAST (cae en 'No existe saldo a favor').
  Requiere:    02-semi_dev_saldos_favor.sql
  Inverso:     volver a aplicar aplicados/20261207-08-proc_ins_semi_dev_saldos_xls.sql
  Base ISO8859_1: sin literales acentuados.
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_SEMI_DEV_SALDOS_XLS (
    P_FILTRO INTEGER,
    P_PARES BLOB SUB_TYPE 1
)
RETURNS (
    TIPO_FILA CHAR(1),
    FILA INTEGER,
    COD_MOV_ORIGEN VARCHAR(20),
    COD_CLIENTE VARCHAR(20),
    MOTIVO VARCHAR(100),
    FILTRO INTEGER,
    CANTIDAD INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_INS_SEMI_DEV_SALDOS_XLS
  Descripcion: Carga en el lote SEMI_DEV_SALDOS_FAVOR (seleccionados) los saldos a favor
    pendientes de los pares de un Excel, recibidos todos juntos en P_PARES: una linea por par,
    'COD_MOVIMIENTO_FONDO;COD_CLIENTE', separadas por salto de linea (se ignoran CR y lineas
    vacias). Por cada par carga los saldos de SALDOS_A_FAVOR con ese movimiento y cliente,
    SALDO > 0 y COD_MOVIMIENTO_FONDO_DEV IS NULL, sin duplicar los que ya estan en el lote.
    Filas devueltas:
    - TIPO_FILA 'O' (omitida): un par que no se cargo, con FILA (numero de linea) y MOTIVO.
    - TIPO_FILA 'R' (resumen): la ultima, con FILTRO, CANTIDAD de saldos agregados y
      RESULTADO/MENSAJE_ERROR.
    P_FILTRO NULL abre un lote nuevo (GEN_FILTRO_SEMI); con valor agrega al lote.
  Ultima modificacion: 2026-12-07
*/
DECLARE VARIABLE LARGO INTEGER;
DECLARE VARIABLE POS INTEGER;
DECLARE VARIABLE SEP INTEGER;
DECLARE VARIABLE LINEA VARCHAR(100);
DECLARE VARIABLE MOV BIGINT;
DECLARE VARIABLE CLI BIGINT;
DECLARE VARIABLE CANT_TOT INTEGER;
DECLARE VARIABLE CANT_OK INTEGER;
DECLARE VARIABLE NRO_FILA INTEGER;
DECLARE VARIABLE TOTAL_CARGADOS INTEGER;
BEGIN
  LARGO = COALESCE(CHAR_LENGTH(:P_PARES), 0);

  IF (:LARGO = 0) THEN
  BEGIN
    TIPO_FILA = 'R';
    FILTRO = :P_FILTRO;
    CANTIDAD = 0;
    RESULTADO = 0;
    MENSAJE_ERROR = 'El archivo no tiene pares de movimiento y cliente para cargar.';
    SUSPEND;
    EXIT;
  END

  FILTRO = :P_FILTRO;
  IF (:FILTRO IS NULL) THEN
    FILTRO = GEN_ID(GEN_FILTRO_SEMI, 1);

  TOTAL_CARGADOS = 0;
  NRO_FILA = 0;
  POS = 1;

  WHILE (:POS <= :LARGO) DO
  BEGIN
    SEP = POSITION(ASCII_CHAR(10), :P_PARES, :POS);
    IF (:SEP = 0) THEN
      SEP = :LARGO + 1;

    LINEA = TRIM(REPLACE(SUBSTRING(:P_PARES FROM :POS FOR :SEP - :POS), ASCII_CHAR(13), ''));
    POS = :SEP + 1;
    NRO_FILA = :NRO_FILA + 1;

    IF (:LINEA <> '') THEN
    BEGIN
      FILA = :NRO_FILA;
      SEP = POSITION(';', :LINEA);
      COD_MOV_ORIGEN = TRIM(IIF(:SEP > 0, SUBSTRING(:LINEA FROM 1 FOR :SEP - 1), :LINEA));
      COD_CLIENTE = TRIM(IIF(:SEP > 0, SUBSTRING(:LINEA FROM :SEP + 1), ''));

      IF (:COD_MOV_ORIGEN NOT SIMILAR TO '[0-9]{1,10}' OR :COD_CLIENTE NOT SIMILAR TO '[0-9]{1,10}') THEN
      BEGIN
        TIPO_FILA = 'O';
        MOTIVO = 'Fila invalida: se esperan movimiento y cliente numericos';
        SUSPEND;
      END
      ELSE
      BEGIN
        MOV = CAST(:COD_MOV_ORIGEN AS BIGINT);
        CLI = CAST(:COD_CLIENTE AS BIGINT);

        SELECT COUNT(*), SUM(IIF(S.SALDO > 0 AND S.COD_MOVIMIENTO_FONDO_DEV IS NULL, 1, 0))
        FROM SALDOS_A_FAVOR S
        WHERE S.COD_MOVIMIENTO_FONDO = :MOV AND S.COD_CLIENTE = :CLI
        INTO :CANT_TOT, :CANT_OK;

        IF (:CANT_TOT = 0) THEN
        BEGIN
          TIPO_FILA = 'O';
          MOTIVO = 'No existe saldo a favor para ese movimiento y cliente';
          SUSPEND;
        END
        ELSE IF (COALESCE(:CANT_OK, 0) = 0) THEN
        BEGIN
          TIPO_FILA = 'O';
          MOTIVO = 'Sin saldo pendiente (ya devuelto, aplicado o en cero)';
          SUSPEND;
        END
        ELSE
        BEGIN
          INSERT INTO SEMI_DEV_SALDOS_FAVOR (FILTRO, COD_SALDO_A_FAVOR, SELECCION, SALDO, ORIGEN)
          SELECT :FILTRO, S.COD_SALDO_A_FAVOR, 1, S.SALDO, 'X'
          FROM SALDOS_A_FAVOR S
          WHERE S.COD_MOVIMIENTO_FONDO = :MOV
          AND S.COD_CLIENTE = :CLI
          AND S.SALDO > 0
          AND S.COD_MOVIMIENTO_FONDO_DEV IS NULL
          AND NOT EXISTS(SELECT 1 FROM SEMI_DEV_SALDOS_FAVOR X
                         WHERE X.FILTRO = :FILTRO AND X.COD_SALDO_A_FAVOR = S.COD_SALDO_A_FAVOR);

          TOTAL_CARGADOS = :TOTAL_CARGADOS + ROW_COUNT;
        END
      END
    END
  END

  TIPO_FILA = 'R';
  FILA = NULL;
  COD_MOV_ORIGEN = NULL;
  COD_CLIENTE = NULL;
  MOTIVO = NULL;
  CANTIDAD = :TOTAL_CARGADOS;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  SUSPEND;
END^

SET TERM ; ^
