-- Change: ap-tarea-7172-pasivos-pagos-excel-mayor | Task: 1.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-10
/*
  Change: ap-tarea-7172-pasivos-pagos-excel-mayor | Task: 1.6
  Objeto NUEVO (con su webservice homonimo, task 2.2). Requiere 02-prv-get-pagos-pasivo-corte.sql.
  Inverso: DROP PROCEDURE PROC_LIST_PAGOS_PASIVO_CORTE;
  Archivo solo ASCII a proposito (base ISO8859_1): los mensajes se redactaron sin acentos.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_PAGOS_PASIVO_CORTE (
    P_COD_MOVIMIENTO_FONDO INTEGER,
    P_COD_CUENTA INTEGER,
    P_ITEM INTEGER,
    P_FECHA_CORTE DATE
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    FECHA DATE,
    NRO_COMPROBANTE VARCHAR(15),
    TIPO_COMPROBANTE VARCHAR(25),
    CONCEPTO VARCHAR(50),
    MONTO_PAGADO DECIMAL(18,3),
    COD_MOVIMIENTO_FONDO_PAGO INTEGER
)
AS
BEGIN
  /*
    Nombre: PROC_LIST_PAGOS_PASIVO_CORTE
    Descripcion: Pagos de una linea de pasivo financiero con fecha <= P_FECHA_CORTE (datos de
      PRV_GET_PAGOS_PASIVO_CORTE); su suma es el PAGADO_CORTE de PROC_LIST_SALDOS_PASIVOS_CORTE. Si falta un
      parametro devuelve una sola fila con RESULTADO = 0 y MENSAJE_ERROR. Sin pagos no devuelve filas.
      Alimenta GRILLA_PAGOS de abm/consulta_saldos_pasivos.
    Ultima modificacion: 2026-12-10 - ap-tarea-7172-pasivos-pagos-excel-mayor (tarea #7172, ticket #75219)
  */

  IF (:P_COD_MOVIMIENTO_FONDO IS NULL OR :P_COD_CUENTA IS NULL OR :P_ITEM IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta indicar el pasivo (movimiento, cuenta e item)';
    SUSPEND;
    EXIT;
  END

  IF (:P_FECHA_CORTE IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta ingresar la fecha de corte (Saldo al)';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  FOR
    SELECT P.FECHA, P.NRO_COMPROBANTE, P.TIPO_COMPROBANTE, P.CONCEPTO, P.MONTO_PAGADO,
      P.COD_MOVIMIENTO_FONDO_PAGO
    FROM PRV_GET_PAGOS_PASIVO_CORTE(:P_COD_MOVIMIENTO_FONDO, :P_COD_CUENTA, :P_ITEM, :P_FECHA_CORTE) P
    INTO :FECHA, :NRO_COMPROBANTE, :TIPO_COMPROBANTE, :CONCEPTO, :MONTO_PAGADO, :COD_MOVIMIENTO_FONDO_PAGO
  DO
    SUSPEND;
END^

SET TERM ; ^
