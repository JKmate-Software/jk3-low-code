-- Change: ap-tarea-7172-pasivos-pagos-excel-mayor | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-10
/*
  Change: ap-tarea-7172-pasivos-pagos-excel-mayor | Task: 1.5
  Modifica un objeto existente. Respaldo: ../rollback/PROC_LIST_SALDOS_PASIVOS_CORTE-rollback.sql (task 1.2).
  Requiere: 01-prv-get-saldos-pasivos-corte.sql aplicado antes (P_INCLUIR_CANCELADOS del privado).
  Cambios:
    - Parametro nuevo P_INCLUIR_CANCELADOS SMALLINT DEFAULT 0 (se pasa al privado; NULL = 0).
    - Salida en el orden de las columnas de GRILLA_SALDOS (el Excel de BTN_EXPORTAR la sigue), sin EMPRESA y
      con COD_CUENTA (clave de la linea para PROC_LIST_PAGOS_PASIVO_CORTE).
  Unico consumidor (JKMT_DONDE_SE_USA, 2026-12-10): abm/consulta_saldos_pasivos FORM_SCRIPTS, que se adapta en
  este mismo change. Validaciones y calculo de totales sin cambios.

  Archivo solo ASCII a proposito (base ISO8859_1): los mensajes se redactaron sin acentos.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_SALDOS_PASIVOS_CORTE (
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
    FECHA DATE,
    NRO_DOCUMENTO VARCHAR(30),
    MONTO_ORIGINAL DECIMAL(18,3),
    PAGADO_CORTE DECIMAL(18,3),
    SALDO_CORTE DECIMAL(18,3),
    NRO_COMPROBANTE VARCHAR(15),
    TERCERO VARCHAR(100),
    CUENTA_FONDO VARCHAR(50),
    CONCEPTO VARCHAR(50),
    LEYENDA VARCHAR(50),
    COD_MOVIMIENTO_FONDO INTEGER,
    COD_CUENTA INTEGER,
    ITEM INTEGER,
    TOTAL_MONTO_ORIGINAL DECIMAL(18,3),
    TOTAL_PAGADO_CORTE DECIMAL(18,3),
    TOTAL_SALDO_CORTE DECIMAL(18,3)
)
AS
BEGIN
  /*
    Nombre: PROC_LIST_SALDOS_PASIVOS_CORTE
    Descripcion: Saldos de pasivos financieros a una fecha de corte (P_FECHA_CORTE). Valida los filtros,
      devuelve una fila por pasivo con saldo > 0 (o tambien los cancelados si P_INCLUIR_CANCELADOS = 1; datos
      de PRV_GET_SALDOS_PASIVOS_CORTE) y los totales de MONTO_ORIGINAL, PAGADO_CORTE y SALDO_CORTE repetidos
      en cada fila. Si un filtro es invalido devuelve una sola fila con RESULTADO = 0 y MENSAJE_ERROR.
      Alimenta GRILLA_SALDOS de abm/consulta_saldos_pasivos.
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

  SELECT COALESCE(SUM(P.MONTO_ORIGINAL), 0), COALESCE(SUM(P.PAGADO_CORTE), 0), COALESCE(SUM(P.SALDO_CORTE), 0)
  FROM PRV_GET_SALDOS_PASIVOS_CORTE(:P_FECHA_DESDE, :P_FECHA_HASTA, :P_FECHA_CORTE, :P_NRO_DOCUMENTO,
    :P_COD_CUENTA, :P_INCLUIR_CANCELADOS) P
  INTO :TOTAL_MONTO_ORIGINAL, :TOTAL_PAGADO_CORTE, :TOTAL_SALDO_CORTE;

  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  FOR
    SELECT P.FECHA, P.NRO_DOCUMENTO, P.MONTO_ORIGINAL, P.PAGADO_CORTE, P.SALDO_CORTE, P.NRO_COMPROBANTE,
      P.TERCERO, P.CUENTA_FONDO, P.CONCEPTO, P.LEYENDA, P.COD_MOVIMIENTO_FONDO, P.COD_CUENTA, P.ITEM
    FROM PRV_GET_SALDOS_PASIVOS_CORTE(:P_FECHA_DESDE, :P_FECHA_HASTA, :P_FECHA_CORTE, :P_NRO_DOCUMENTO,
      :P_COD_CUENTA, :P_INCLUIR_CANCELADOS) P
    INTO :FECHA, :NRO_DOCUMENTO, :MONTO_ORIGINAL, :PAGADO_CORTE, :SALDO_CORTE, :NRO_COMPROBANTE,
      :TERCERO, :CUENTA_FONDO, :CONCEPTO, :LEYENDA, :COD_MOVIMIENTO_FONDO, :COD_CUENTA, :ITEM
  DO
    SUSPEND;
END^

SET TERM ; ^
