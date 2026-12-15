-- Change: apt-pagos-pasivos-revertidos-neteo-debitos | Task: 2.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-23
/*
  Change: apt-pagos-pasivos-revertidos-neteo-debitos | Task: 2.5
  Copia de aplicados/20261019-02-proc-list-saldos-pasivos-corte.sql (change amo-saldos-pasivos-fecha-corte), sin
  cambios de logica: trae la consulta de saldos a fecha de corte a las bases que no la tienen (JARDINESTEPICDEV
  al 2026-11-23). Requiere PRV_GET_SALDOS_PASIVOS_CORTE (task 2.4) ya creado.
  Objeto nuevo en JARDINESTEPICDEV. Inverso (antes de borrar el privado):
    DROP PROCEDURE PROC_LIST_SALDOS_PASIVOS_CORTE;

  Archivo solo ASCII a proposito (base ISO8859_1): los mensajes se redactaron sin acentos.
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_SALDOS_PASIVOS_CORTE (
    P_FECHA_DESDE DATE,
    P_FECHA_HASTA DATE,
    P_FECHA_CORTE DATE,
    P_NRO_DOCUMENTO VARCHAR(30),
    P_COD_CUENTA INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_MOVIMIENTO_FONDO INTEGER,
    ITEM INTEGER,
    FECHA DATE,
    CUENTA_FONDO VARCHAR(50),
    TERCERO VARCHAR(100),
    NRO_DOCUMENTO VARCHAR(30),
    NRO_COMPROBANTE VARCHAR(15),
    LEYENDA VARCHAR(50),
    CONCEPTO VARCHAR(50),
    EMPRESA VARCHAR(50),
    MONTO_ORIGINAL DECIMAL(18,3),
    PAGADO_CORTE DECIMAL(18,3),
    SALDO_CORTE DECIMAL(18,3),
    TOTAL_MONTO_ORIGINAL DECIMAL(18,3),
    TOTAL_PAGADO_CORTE DECIMAL(18,3),
    TOTAL_SALDO_CORTE DECIMAL(18,3)
)
AS
BEGIN
  /*
    Nombre: PROC_LIST_SALDOS_PASIVOS_CORTE
    Descripcion: Saldos de pasivos financieros a una fecha de corte (P_FECHA_CORTE). Valida los filtros,
      devuelve una fila por pasivo con saldo > 0 (datos de PRV_GET_SALDOS_PASIVOS_CORTE) y los totales de
      MONTO_ORIGINAL, PAGADO_CORTE y SALDO_CORTE repetidos en cada fila. Si un filtro es invalido devuelve
      una sola fila con RESULTADO = 0 y MENSAJE_ERROR. Alimenta GRILLA_SALDOS de
      abm/saldos_pasivos_financieros.
    Ultima modificacion: 2026-10-19 - saldos_pasivos_financieros, tarea #D-6373 (ticket #74486)
  */

  RESULTADO = 0;
  P_NRO_DOCUMENTO = NULLIF(TRIM(:P_NRO_DOCUMENTO), '');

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

  SELECT COALESCE(SUM(P.MONTO_ORIGINAL), 0), COALESCE(SUM(P.PAGADO_CORTE), 0), COALESCE(SUM(P.SALDO_CORTE), 0)
  FROM PRV_GET_SALDOS_PASIVOS_CORTE(:P_FECHA_DESDE, :P_FECHA_HASTA, :P_FECHA_CORTE, :P_NRO_DOCUMENTO,
    :P_COD_CUENTA) P
  INTO :TOTAL_MONTO_ORIGINAL, :TOTAL_PAGADO_CORTE, :TOTAL_SALDO_CORTE;

  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  FOR
    SELECT P.COD_MOVIMIENTO_FONDO, P.ITEM, P.FECHA, P.CUENTA_FONDO, P.TERCERO, P.NRO_DOCUMENTO,
      P.NRO_COMPROBANTE, P.LEYENDA, P.CONCEPTO, P.EMPRESA, P.MONTO_ORIGINAL, P.PAGADO_CORTE, P.SALDO_CORTE
    FROM PRV_GET_SALDOS_PASIVOS_CORTE(:P_FECHA_DESDE, :P_FECHA_HASTA, :P_FECHA_CORTE, :P_NRO_DOCUMENTO,
      :P_COD_CUENTA) P
    INTO :COD_MOVIMIENTO_FONDO, :ITEM, :FECHA, :CUENTA_FONDO, :TERCERO, :NRO_DOCUMENTO,
      :NRO_COMPROBANTE, :LEYENDA, :CONCEPTO, :EMPRESA, :MONTO_ORIGINAL, :PAGADO_CORTE, :SALDO_CORTE
  DO
    SUSPEND;
END^

SET TERM ; ^
