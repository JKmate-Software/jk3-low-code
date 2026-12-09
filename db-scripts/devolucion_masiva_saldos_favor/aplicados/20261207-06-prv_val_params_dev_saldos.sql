-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      PRV_VAL_PARAMS_DEV_SALDOS (procedure NUEVO, privado; design D6)
  Requiere:    02-semi_dev_saldos_favor.sql
  Inverso:     DROP PROCEDURE PRV_VAL_PARAMS_DEV_SALDOS;
               (despues de borrar PROC_GET_SEMI_DEV_SAL_PREVIEW y PROC_UPD_SEMI_DEV_SALDOS_FAV)
  Base ISO8859_1: sin literales acentuados.
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_VAL_PARAMS_DEV_SALDOS (
    P_FILTRO INTEGER,
    P_MODALIDAD CHAR(1),
    P_FECHA_DEV DATE,
    P_COD_TIPO_COMPROBANTE INTEGER,
    P_COD_TALONARIO INTEGER,
    P_COD_CUENTA_HABER INTEGER
)
RETURNS (
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PRV_VAL_PARAMS_DEV_SALDOS
  Descripcion: Valida los parametros comunes de la previsualizacion y la generacion de
    devoluciones. MENSAJE_ERROR NULL = todo bien; si no, el primer problema encontrado:
    lote, modalidad ('S'/'C'), fecha, tipo de comprobante existente, talonario habilitado
    para ese tipo (TALONARIOS_TIPOS_COMPROBANTES), cuenta haber existente y al menos un saldo
    seleccionado en el lote.
  Precondiciones: ninguna.
  Postcondiciones: no modifica nada.
  Ultima modificacion: 2026-12-07
*/
BEGIN
  MENSAJE_ERROR = NULL;

  IF (:P_FILTRO IS NULL) THEN
    MENSAJE_ERROR = 'Falta el lote (P_FILTRO).';
  ELSE IF (COALESCE(:P_MODALIDAD, '') NOT IN ('S', 'C')) THEN
    MENSAJE_ERROR = 'Indique la modalidad: una devolucion por saldo o una por cliente.';
  ELSE IF (:P_FECHA_DEV IS NULL) THEN
    MENSAJE_ERROR = 'Indique la fecha de devolucion.';
  ELSE IF (:P_COD_TIPO_COMPROBANTE IS NULL
           OR NOT EXISTS(SELECT 1 FROM TIPOS_COMPROBANTES T
                         WHERE T.COD_TIPO_COMPROBANTE = :P_COD_TIPO_COMPROBANTE)) THEN
    MENSAJE_ERROR = 'Indique el tipo de comprobante.';
  ELSE IF (:P_COD_TALONARIO IS NULL
           OR NOT EXISTS(SELECT 1 FROM TALONARIOS_TIPOS_COMPROBANTES T
                         WHERE T.COD_TALONARIO = :P_COD_TALONARIO
                         AND T.COD_TIPO_COMPROBANTE = :P_COD_TIPO_COMPROBANTE)) THEN
    MENSAJE_ERROR = 'Indique un talonario habilitado para el tipo de comprobante.';
  ELSE IF (:P_COD_CUENTA_HABER IS NULL
           OR NOT EXISTS(SELECT 1 FROM CUENTAS_FONDOS C WHERE C.COD_CUENTA = :P_COD_CUENTA_HABER)) THEN
    MENSAJE_ERROR = 'Indique la cuenta haber.';
  ELSE IF (NOT EXISTS(SELECT 1 FROM SEMI_DEV_SALDOS_FAVOR X
                      WHERE X.FILTRO = :P_FILTRO AND X.SELECCION = 1)) THEN
    MENSAJE_ERROR = 'No hay saldos seleccionados.';

  SUSPEND;
END^

SET TERM ; ^
