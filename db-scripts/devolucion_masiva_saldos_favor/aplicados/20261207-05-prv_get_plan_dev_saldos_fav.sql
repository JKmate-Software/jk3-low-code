-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      PRV_GET_PLAN_DEV_SALDOS_FAV (procedure NUEVO, privado; design D3)
  Requiere:    02-semi_dev_saldos_favor.sql
  Inverso:     DROP PROCEDURE PRV_GET_PLAN_DEV_SALDOS_FAV;
               (despues de borrar PROC_GET_SEMI_DEV_SAL_PREVIEW y PROC_UPD_SEMI_DEV_SALDOS_FAV)
  Base ISO8859_1: sin literales acentuados.
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_PLAN_DEV_SALDOS_FAV (
    P_FILTRO INTEGER,
    P_MODALIDAD CHAR(1),
    P_FECHA_DEV DATE
)
RETURNS (
    NRO_DEV INTEGER,
    COD_CLIENTE INTEGER,
    CLIENTE VARCHAR(100),
    FECHA DATE,
    COD_SALDO_A_FAVOR INTEGER,
    COD_MOV_ORIGEN INTEGER,
    CONCEPTO_ORIGEN VARCHAR(50),
    SALDO DECIMAL(18, 3)
)
AS
/*
  Nombre: PRV_GET_PLAN_DEV_SALDOS_FAV
  Descripcion: Plan de devoluciones de los saldos seleccionados del lote SEMI_DEV_SALDOS_FAVOR:
    una fila por saldo con la devolucion (NRO_DEV) a la que va. Lo usan la previsualizacion y la
    generacion, para que no puedan diferir.
    - FECHA: la mayor entre la fecha del saldo y P_FECHA_DEV.
    - NRO_DEV: P_MODALIDAD 'S' = una devolucion por saldo; 'C' = una por cliente y FECHA.
      Orden (y numeracion): FECHA, nombre del cliente, COD_CLIENTE, COD_SALDO_A_FAVOR.
    - SALDO: el actual de SALDOS_A_FAVOR (la generacion verifica antes que coincida con el del
      lote).
  Precondiciones: P_FILTRO, P_MODALIDAD ('S'/'C') y P_FECHA_DEV validados por el llamador.
  Postcondiciones: no modifica nada.
  Ultima modificacion: 2026-12-07
*/
DECLARE VARIABLE CLAVE VARCHAR(40);
DECLARE VARIABLE CLAVE_ANT VARCHAR(40);
BEGIN
  NRO_DEV = 0;
  CLAVE_ANT = '';

  FOR
    SELECT S.COD_SALDO_A_FAVOR, S.COD_CLIENTE, C.NOMBRE,
      MAXVALUE(S.FECHA, :P_FECHA_DEV), S.COD_MOVIMIENTO_FONDO, S.SALDO,
      TRIM(M.CONCEPTO)
    FROM SEMI_DEV_SALDOS_FAVOR X
    INNER JOIN SALDOS_A_FAVOR S ON S.COD_SALDO_A_FAVOR = X.COD_SALDO_A_FAVOR
    INNER JOIN CLIENTES C ON C.COD_CLIENTE = S.COD_CLIENTE
    LEFT JOIN MOVIMIENTOS_FONDOS M ON M.COD_MOVIMIENTO_FONDO = S.COD_MOVIMIENTO_FONDO
    WHERE X.FILTRO = :P_FILTRO
    AND X.SELECCION = 1
    ORDER BY 4, 3, 2, 1
    INTO :COD_SALDO_A_FAVOR, :COD_CLIENTE, :CLIENTE,
      :FECHA, :COD_MOV_ORIGEN, :SALDO,
      :CONCEPTO_ORIGEN
  DO
  BEGIN
    IF (:P_MODALIDAD = 'C') THEN
      CLAVE = :COD_CLIENTE || '|' || :FECHA;
    ELSE
      CLAVE = :COD_SALDO_A_FAVOR;

    IF (:CLAVE <> :CLAVE_ANT) THEN
    BEGIN
      NRO_DEV = :NRO_DEV + 1;
      CLAVE_ANT = :CLAVE;
    END

    SUSPEND;
  END
END^

SET TERM ; ^
