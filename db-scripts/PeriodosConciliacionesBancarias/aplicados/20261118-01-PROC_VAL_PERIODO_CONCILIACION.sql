-- Change: dreg-periodos-conciliacion-abm-entendible | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 01 - PROC_VAL_PERIODO_CONCILIACION (nuevo)
-- Change: dreg-periodos-conciliacion-abm-entendible | Task: 1.2 | Base destino: DESARROLLO
-- Valida un período de conciliación bancaria antes de guardarlo en abm/PeriodosConciliacionesBancarias.
-- Solo lectura. Inverso: DROP PROCEDURE PROC_VAL_PERIODO_CONCILIACION;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_VAL_PERIODO_CONCILIACION (
    P_COD_CONCILIACION_BANCARIA INTEGER,
    P_COD_CUENTA_FONDO INTEGER,
    P_FECHA_EXTRACTO_DESDE DATE,
    P_FECHA_EXTRACTO_HASTA DATE,
    P_FECHA_PENDIENTE_DESDE DATE,
    P_FECHA_PENDIENTE_HASTA DATE
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_VAL_PERIODO_CONCILIACION
  Descripción: Valida un período de conciliación bancaria (CONCILIACIONES_BANCARIAS) antes de
    guardarlo en abm/PeriodosConciliacionesBancarias. No escribe nada. Devuelve RESULTADO = 1 si es
    válido; si no, RESULTADO = 0 y en MENSAJE_ERROR todos los problemas, uno por línea (LF).
    Reglas: obligatorios presentes; desde <= hasta en el extracto y en los movimientos del sistema;
    el extracto no se superpone con otro período de la misma cuenta (se listan hasta 3); un período
    cerrado (FECHA_CIERRE cargada) no se modifica. P_COD_CONCILIACION_BANCARIA es NULL en un alta.
  Última modificación: 2026-11-18 dreg - change dreg-periodos-conciliacion-abm-entendible: creación.
*/
DECLARE VARIABLE V_ERRORES VARCHAR(4000);
DECLARE VARIABLE V_LF CHAR(1);
DECLARE VARIABLE V_NRO INTEGER;
DECLARE VARIABLE V_DESDE DATE;
DECLARE VARIABLE V_HASTA DATE;
DECLARE VARIABLE V_FECHA_CIERRE DATE;
DECLARE VARIABLE V_TXT_DESDE VARCHAR(10);
DECLARE VARIABLE V_TXT_HASTA VARCHAR(10);
BEGIN
  V_LF = ASCII_CHAR(10);
  V_ERRORES = '';

  -- Obligatorios
  IF (:P_COD_CUENTA_FONDO IS NULL) THEN
    V_ERRORES = :V_ERRORES || 'Falta elegir la cuenta bancaria.' || :V_LF;
  IF (:P_FECHA_EXTRACTO_DESDE IS NULL) THEN
    V_ERRORES = :V_ERRORES || 'Falta la fecha inicial del extracto del banco.' || :V_LF;
  IF (:P_FECHA_EXTRACTO_HASTA IS NULL) THEN
    V_ERRORES = :V_ERRORES || 'Falta la fecha final del extracto del banco.' || :V_LF;
  IF (:P_FECHA_PENDIENTE_HASTA IS NULL) THEN
    V_ERRORES = :V_ERRORES || 'Falta la fecha hasta de los movimientos del sistema.' || :V_LF;

  -- Rangos ordenados
  IF (:P_FECHA_EXTRACTO_DESDE > :P_FECHA_EXTRACTO_HASTA) THEN
  BEGIN
    V_TXT_DESDE = LPAD(CAST(EXTRACT(DAY FROM :P_FECHA_EXTRACTO_DESDE) AS VARCHAR(2)), 2, '0') || '/' ||
                  LPAD(CAST(EXTRACT(MONTH FROM :P_FECHA_EXTRACTO_DESDE) AS VARCHAR(2)), 2, '0') || '/' ||
                  CAST(EXTRACT(YEAR FROM :P_FECHA_EXTRACTO_DESDE) AS VARCHAR(4));
    V_TXT_HASTA = LPAD(CAST(EXTRACT(DAY FROM :P_FECHA_EXTRACTO_HASTA) AS VARCHAR(2)), 2, '0') || '/' ||
                  LPAD(CAST(EXTRACT(MONTH FROM :P_FECHA_EXTRACTO_HASTA) AS VARCHAR(2)), 2, '0') || '/' ||
                  CAST(EXTRACT(YEAR FROM :P_FECHA_EXTRACTO_HASTA) AS VARCHAR(4));
    V_ERRORES = :V_ERRORES || 'La fecha inicial del extracto (' || :V_TXT_DESDE ||
                ') no puede ser posterior a la final (' || :V_TXT_HASTA || ').' || :V_LF;
  END

  IF (:P_FECHA_PENDIENTE_DESDE > :P_FECHA_PENDIENTE_HASTA) THEN
  BEGIN
    V_TXT_DESDE = LPAD(CAST(EXTRACT(DAY FROM :P_FECHA_PENDIENTE_DESDE) AS VARCHAR(2)), 2, '0') || '/' ||
                  LPAD(CAST(EXTRACT(MONTH FROM :P_FECHA_PENDIENTE_DESDE) AS VARCHAR(2)), 2, '0') || '/' ||
                  CAST(EXTRACT(YEAR FROM :P_FECHA_PENDIENTE_DESDE) AS VARCHAR(4));
    V_TXT_HASTA = LPAD(CAST(EXTRACT(DAY FROM :P_FECHA_PENDIENTE_HASTA) AS VARCHAR(2)), 2, '0') || '/' ||
                  LPAD(CAST(EXTRACT(MONTH FROM :P_FECHA_PENDIENTE_HASTA) AS VARCHAR(2)), 2, '0') || '/' ||
                  CAST(EXTRACT(YEAR FROM :P_FECHA_PENDIENTE_HASTA) AS VARCHAR(4));
    V_ERRORES = :V_ERRORES || 'La fecha desde de los movimientos del sistema (' || :V_TXT_DESDE ||
                ') no puede ser posterior a la fecha hasta (' || :V_TXT_HASTA || ').' || :V_LF;
  END

  -- Período cerrado
  IF (:P_COD_CONCILIACION_BANCARIA IS NOT NULL) THEN
  BEGIN
    V_FECHA_CIERRE = NULL;
    SELECT C.FECHA_CIERRE
    FROM CONCILIACIONES_BANCARIAS C
    WHERE C.COD_CONCILIACION_BANCARIA = :P_COD_CONCILIACION_BANCARIA
    INTO :V_FECHA_CIERRE;

    IF (:V_FECHA_CIERRE IS NOT NULL) THEN
    BEGIN
      V_TXT_DESDE = LPAD(CAST(EXTRACT(DAY FROM :V_FECHA_CIERRE) AS VARCHAR(2)), 2, '0') || '/' ||
                    LPAD(CAST(EXTRACT(MONTH FROM :V_FECHA_CIERRE) AS VARCHAR(2)), 2, '0') || '/' ||
                    CAST(EXTRACT(YEAR FROM :V_FECHA_CIERRE) AS VARCHAR(4));
      V_ERRORES = :V_ERRORES || 'El período está cerrado desde el ' || :V_TXT_DESDE ||
                  ': no se puede modificar.' || :V_LF;
    END
  END

  -- Superposición del extracto con otros períodos de la misma cuenta
  IF (:P_COD_CUENTA_FONDO IS NOT NULL AND :P_FECHA_EXTRACTO_DESDE IS NOT NULL AND
      :P_FECHA_EXTRACTO_HASTA IS NOT NULL AND :P_FECHA_EXTRACTO_DESDE <= :P_FECHA_EXTRACTO_HASTA) THEN
  BEGIN
    FOR
      SELECT FIRST 3 C.NRO_CONCILIACION, C.FECHA_EXTRACTO_DESDE, C.FECHA_EXTRACTO_HASTA
      FROM CONCILIACIONES_BANCARIAS C
      WHERE C.COD_CUENTA_FONDO = :P_COD_CUENTA_FONDO
        AND C.COD_CONCILIACION_BANCARIA IS DISTINCT FROM :P_COD_CONCILIACION_BANCARIA
        AND C.FECHA_EXTRACTO_DESDE <= :P_FECHA_EXTRACTO_HASTA
        AND C.FECHA_EXTRACTO_HASTA >= :P_FECHA_EXTRACTO_DESDE
      ORDER BY C.FECHA_EXTRACTO_DESDE
      INTO :V_NRO, :V_DESDE, :V_HASTA
    DO
    BEGIN
      V_TXT_DESDE = LPAD(CAST(EXTRACT(DAY FROM :V_DESDE) AS VARCHAR(2)), 2, '0') || '/' ||
                    LPAD(CAST(EXTRACT(MONTH FROM :V_DESDE) AS VARCHAR(2)), 2, '0') || '/' ||
                    CAST(EXTRACT(YEAR FROM :V_DESDE) AS VARCHAR(4));
      V_TXT_HASTA = LPAD(CAST(EXTRACT(DAY FROM :V_HASTA) AS VARCHAR(2)), 2, '0') || '/' ||
                    LPAD(CAST(EXTRACT(MONTH FROM :V_HASTA) AS VARCHAR(2)), 2, '0') || '/' ||
                    CAST(EXTRACT(YEAR FROM :V_HASTA) AS VARCHAR(4));
      V_ERRORES = :V_ERRORES || 'El extracto se superpone con el período Nº ' || :V_NRO ||
                  ' de esta cuenta (' || :V_TXT_DESDE || ' al ' || :V_TXT_HASTA || ').' || :V_LF;
    END
  END

  IF (:V_ERRORES = '') THEN
  BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
  END
  ELSE
  BEGIN
    RESULTADO = 0;
    V_ERRORES = TRIM(TRAILING ASCII_CHAR(10) FROM :V_ERRORES);
    IF (CHAR_LENGTH(:V_ERRORES) > 500) THEN
      MENSAJE_ERROR = LEFT(:V_ERRORES, 497) || '...';
    ELSE
      MENSAJE_ERROR = :V_ERRORES;
  END

  SUSPEND;
END^

SET TERM ; ^