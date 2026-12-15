-- Change: ap-tarea-7172-pasivos-pagos-excel-mayor | Task: 1.7 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-10
/*
  Change: ap-tarea-7172-pasivos-pagos-excel-mayor | Task: 1.7
  Objeto NUEVO (con su webservice homonimo, task 2.3). Requiere 01 y 02 aplicados (PRV_GET_SALDOS_PASIVOS_CORTE
  con P_INCLUIR_CANCELADOS y PRV_GET_PAGOS_PASIVO_CORTE); usa tambien PRV_GET_NETEO_PASIVO_MOV (existente).
  Inverso: DROP PROCEDURE PROC_LIST_MAYOR_PASIVOS_CORTE;

  Detalle tipo mayor de los pasivos de la consulta (Excel detallado de BTN_EXPORTAR_MAYOR). Por pasivo:
    PASIVO          alta al HABER por DET_MOVIMIENTOS_FONDOS.HABER bruto (MONTO_ORIGINAL + neteo)
    DEBITO NETEADO  debitos del mismo movimiento, cuenta y tercero al DEBE (solo si hay)
    PAGO            cada pago con fecha <= corte al DEBE (PRV_GET_PAGOS_PASIVO_CORTE)
  SALDO es el acumulado HABER - DEBE del pasivo; la ultima fila de cada pasivo es su SALDO_CORTE.
  Validaciones: las mismas que PROC_LIST_SALDOS_PASIVOS_CORTE.

  Archivo solo ASCII a proposito (base ISO8859_1): mensajes y tipos de movimiento sin acentos.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_MAYOR_PASIVOS_CORTE (
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE,
    P_FECHA_CORTE DATE,
    P_NRO_DOCUMENTO VARCHAR(30),
    P_COD_CUENTA INTEGER,
    P_INCLUIR_CANCELADOS SMALLINT DEFAULT 0
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    FECHA_PASIVO DATE,
    NRO_DOCUMENTO VARCHAR(30),
    TERCERO VARCHAR(100),
    CUENTA_FONDO VARCHAR(50),
    COMPROBANTE_PASIVO VARCHAR(15),
    TIPO_MOVIMIENTO VARCHAR(20),
    FECHA DATE,
    NRO_COMPROBANTE VARCHAR(15),
    CONCEPTO VARCHAR(50),
    DEBE DECIMAL(18,3),
    HABER DECIMAL(18,3),
    SALDO DECIMAL(18,3)
)
AS
DECLARE VARIABLE V_COD_MOVIMIENTO_FONDO INTEGER;
DECLARE VARIABLE V_COD_CUENTA INTEGER;
DECLARE VARIABLE V_ITEM INTEGER;
DECLARE VARIABLE V_MONTO_ORIGINAL DECIMAL(18,3);
DECLARE VARIABLE V_CONCEPTO_PASIVO VARCHAR(50);
DECLARE VARIABLE V_NETEADO DECIMAL(18,3);
BEGIN
  /*
    Nombre: PROC_LIST_MAYOR_PASIVOS_CORTE
    Descripcion: Detalle tipo mayor (Debe/Haber con saldo acumulado) de los pasivos financieros que lista
      PROC_LIST_SALDOS_PASIVOS_CORTE con los mismos filtros: alta del pasivo al Haber por el bruto, debito
      neteado del mismo movimiento y pagos hasta P_FECHA_CORTE al Debe. Si un filtro es invalido devuelve una
      sola fila con RESULTADO = 0 y MENSAJE_ERROR. Alimenta el Excel detallado de abm/consulta_saldos_pasivos.
    Ultima modificacion: 2026-12-10 - ap-tarea-7172-pasivos-pagos-excel-mayor (tarea #7172, ticket #75219)
  */

  RESULTADO = 0;
  P_NRO_DOCUMENTO = NULLIF(TRIM(:P_NRO_DOCUMENTO), '');
  P_INCLUIR_CANCELADOS = COALESCE(:P_INCLUIR_CANCELADOS, 0);

  IF (:P_FECHA_CORTE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta ingresar la fecha de corte (Saldo al)';
    SUSPEND;
    EXIT;
  END

  IF (:P_FECHA_DESDE IS NULL AND :P_FECHA_HASTA IS NULL AND :P_NRO_DOCUMENTO IS NULL
      AND :P_COD_CUENTA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Ingrese al menos un criterio: fecha desde, fecha hasta, cuenta o nro. de documento';
    SUSPEND;
    EXIT;
  END

  IF (:P_FECHA_DESDE > :P_FECHA_HASTA) THEN
  BEGIN
    MENSAJE_ERROR = 'La fecha desde no puede ser posterior a la fecha hasta';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  FOR
    SELECT P.COD_MOVIMIENTO_FONDO, P.COD_CUENTA, P.ITEM, P.FECHA, P.NRO_DOCUMENTO, P.TERCERO, P.CUENTA_FONDO,
      P.NRO_COMPROBANTE, P.CONCEPTO, P.MONTO_ORIGINAL
    FROM PRV_GET_SALDOS_PASIVOS_CORTE(:P_FECHA_DESDE, :P_FECHA_HASTA, :P_FECHA_CORTE, :P_NRO_DOCUMENTO,
      :P_COD_CUENTA, :P_INCLUIR_CANCELADOS) P
    INTO :V_COD_MOVIMIENTO_FONDO, :V_COD_CUENTA, :V_ITEM, :FECHA_PASIVO, :NRO_DOCUMENTO, :TERCERO,
      :CUENTA_FONDO, :COMPROBANTE_PASIVO, :V_CONCEPTO_PASIVO, :V_MONTO_ORIGINAL
  DO
  BEGIN
    EXECUTE PROCEDURE PRV_GET_NETEO_PASIVO_MOV (:V_COD_MOVIMIENTO_FONDO, :V_COD_CUENTA, :V_ITEM)
      RETURNING_VALUES :V_NETEADO;

    /* Alta del pasivo al Haber por el bruto */
    TIPO_MOVIMIENTO = 'PASIVO';
    FECHA = :FECHA_PASIVO;
    NRO_COMPROBANTE = :COMPROBANTE_PASIVO;
    CONCEPTO = :V_CONCEPTO_PASIVO;
    DEBE = 0;
    HABER = :V_MONTO_ORIGINAL + :V_NETEADO;
    SALDO = :HABER;
    SUSPEND;

    /* Debitos del mismo movimiento que netean el pasivo */
    IF (:V_NETEADO > 0) THEN
    BEGIN
      TIPO_MOVIMIENTO = 'DEBITO NETEADO';
      DEBE = :V_NETEADO;
      HABER = 0;
      SALDO = :SALDO - :DEBE;
      SUSPEND;
    END

    /* Pagos hasta el corte */
    TIPO_MOVIMIENTO = 'PAGO';
    HABER = 0;
    FOR
      SELECT G.FECHA, G.NRO_COMPROBANTE, G.CONCEPTO, G.MONTO_PAGADO
      FROM PRV_GET_PAGOS_PASIVO_CORTE(:V_COD_MOVIMIENTO_FONDO, :V_COD_CUENTA, :V_ITEM, :P_FECHA_CORTE) G
      INTO :FECHA, :NRO_COMPROBANTE, :CONCEPTO, :DEBE
    DO
    BEGIN
      SALDO = :SALDO - :DEBE;
      SUSPEND;
    END
  END
END^

SET TERM ; ^
