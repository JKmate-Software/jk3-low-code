-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      PROC_INS_SEMI_DEV_SALDOS_FAV (procedure NUEVO, webservice homonimo; design D1)
  Requiere:    02-semi_dev_saldos_favor.sql
  Inverso:     DROP PROCEDURE PROC_INS_SEMI_DEV_SALDOS_FAV;
  Base ISO8859_1: sin literales acentuados.
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_SEMI_DEV_SALDOS_FAV (
    P_FILTRO INTEGER,
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE,
    P_COD_CLIENTE INTEGER,
    P_ESTADO_CLIENTE VARCHAR(10),
    P_CONCEPTO VARCHAR(50)
)
RETURNS (
    FILTRO INTEGER,
    CANTIDAD INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_INS_SEMI_DEV_SALDOS_FAV
  Descripcion: Carga en el lote SEMI_DEV_SALDOS_FAVOR (seleccionados) los saldos a favor
    pendientes (SALDO > 0, COD_MOVIMIENTO_FONDO_DEV IS NULL) que vienen de un pago
    (COD_MOVIMIENTO_FONDO con valor; los saldos de notas de credito quedan fuera, se devuelven
    con el formulario individual), con fecha entre P_FECHA_DESDE y P_FECHA_HASTA y, si vienen:
    - P_COD_CLIENTE: ese cliente.
    - P_ESTADO_CLIENTE: 'ACTIVO' (alguna solicitud con ESTADOS_DEUDAS.ACTIVA = 1), 'INACTIVO'
      (solicitudes, ninguna activa) o 'SIN' (sin solicitudes); mismo criterio que
      PROC_SALDOS_FAVOR. Vacio = todos.
    - P_CONCEPTO: texto contenido en el concepto del pago original.
    P_FILTRO NULL abre un lote nuevo (GEN_FILTRO_SEMI); con valor agrega al lote. Un saldo que
    ya esta en el lote no se duplica. Devuelve el FILTRO y la CANTIDAD de saldos agregados.
  Ultima modificacion: 2026-12-07
*/
BEGIN
  FILTRO = :P_FILTRO;
  CANTIDAD = 0;
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (:P_FECHA_DESDE IS NULL OR :P_FECHA_HASTA IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Indique la fecha desde y hasta de los saldos a buscar.';
    SUSPEND;
    EXIT;
  END

  IF (:P_FECHA_DESDE > :P_FECHA_HASTA) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'La fecha desde no puede ser posterior a la fecha hasta.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:P_ESTADO_CLIENTE, '') NOT IN ('', 'ACTIVO', 'INACTIVO', 'SIN')) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Estado de cliente invalido: ' || :P_ESTADO_CLIENTE;
    SUSPEND;
    EXIT;
  END

  IF (:FILTRO IS NULL) THEN
    FILTRO = GEN_ID(GEN_FILTRO_SEMI, 1);

  INSERT INTO SEMI_DEV_SALDOS_FAVOR (FILTRO, COD_SALDO_A_FAVOR, SELECCION, SALDO, ORIGEN)
  SELECT :FILTRO, S.COD_SALDO_A_FAVOR, 1, S.SALDO, 'F'
  FROM SALDOS_A_FAVOR S
  LEFT JOIN MOVIMIENTOS_FONDOS M ON M.COD_MOVIMIENTO_FONDO = S.COD_MOVIMIENTO_FONDO
  WHERE S.SALDO > 0
  AND S.COD_MOVIMIENTO_FONDO_DEV IS NULL
  AND S.COD_MOVIMIENTO_FONDO IS NOT NULL
  AND S.FECHA BETWEEN :P_FECHA_DESDE AND :P_FECHA_HASTA
  AND (:P_COD_CLIENTE IS NULL OR S.COD_CLIENTE = :P_COD_CLIENTE)
  AND (COALESCE(:P_CONCEPTO, '') = '' OR M.CONCEPTO CONTAINING :P_CONCEPTO)
  AND (COALESCE(:P_ESTADO_CLIENTE, '') = ''
       OR (:P_ESTADO_CLIENTE = 'ACTIVO'
           AND EXISTS(SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS CP
                      INNER JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = CP.COD_ESTADO_DEUDA
                      WHERE CP.COD_CLIENTE = S.COD_CLIENTE AND E.ACTIVA = 1))
       OR (:P_ESTADO_CLIENTE = 'INACTIVO'
           AND EXISTS(SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS CP
                      WHERE CP.COD_CLIENTE = S.COD_CLIENTE)
           AND NOT EXISTS(SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS CP
                          INNER JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = CP.COD_ESTADO_DEUDA
                          WHERE CP.COD_CLIENTE = S.COD_CLIENTE AND E.ACTIVA = 1))
       OR (:P_ESTADO_CLIENTE = 'SIN'
           AND NOT EXISTS(SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS CP
                          WHERE CP.COD_CLIENTE = S.COD_CLIENTE)))
  AND NOT EXISTS(SELECT 1 FROM SEMI_DEV_SALDOS_FAVOR X
                 WHERE X.FILTRO = :FILTRO AND X.COD_SALDO_A_FAVOR = S.COD_SALDO_A_FAVOR);

  CANTIDAD = ROW_COUNT;
  SUSPEND;
END^

SET TERM ; ^
