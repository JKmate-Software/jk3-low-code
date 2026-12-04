-- =====================================================================================
-- Despliegue en FUTURO (testing): ABM de períodos de conciliación (abm/PeriodosConciliacionesBancarias)
-- Base destino: 192.168.101.118:C:\JAKEMATE\BASE\FUTURO6420260907.FDB (alias futuro64-test)
-- NO correr en producción (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) sin probarlo antes en testing.
-- Origen: DESARROLLO, change dreg-periodos-conciliacion-abm-entendible (paso 2).
-- Armado: 2026-11-18. Lo corre el desarrollador a mano (SQLHammer); no se registra en db-scripts/aplicados.
-- Codificación del archivo: UTF-8, con los acentos escritos tal cual (mismo texto que DESARROLLO).
--   En SQLHammer conectar con charset ISO8859_1 (el de la base) o UTF8, nunca NONE.
--
-- Contenido:
--   01  PROC_VAL_PERIODO_CONCILIACION (nuevo): validación del período al guardar. Solo lectura.
--       Reejecutable (CREATE OR ALTER).
--
-- Queda fuera de este script (verificado en testing el 2026-11-18):
--   - Estructura del formulario, eventos y webservice: los baja el desarrollador. El webservice
--     PROC_VAL_PERIODO_CONCILIACION (111741997, 6 parámetros) todavía NO está en testing: tiene que
--     llegar al bajar el formulario (así llegó PROC_VAL_FORMATO_CARTOLA). Sin él, el ABM no deja guardar
--     ("No se pudo validar el período"). Ver la verificación al final.
--   - PROC_GET_BANCO_X_CONCILIACION, PROC_GET_CUENTAS_BANCOS y PROC_GET_TOTAL_SEMI_CARTOLA_BA ya existen.
--   - La tabla CONCILIACIONES_BANCARIAS no cambia.
--   - La ayuda asistida del formulario (11174592) no existe en testing: no se toca.
--
-- Datos de testing a tener en cuenta (no se modifican): 1186 períodos (124 abiertos), 19 pares de
-- períodos con extractos superpuestos y 1 con saldo inicial negativo. Los superpuestos y los cerrados
-- ya no se pueden volver a guardar sin corregir; el saldo negativo ahora se admite.
--
-- Verificación y reversión: al final del archivo, comentadas.
-- =====================================================================================


-- -------------------------------------------------------------------------------------
-- 01 - PROC_VAL_PERIODO_CONCILIACION (nuevo)
-- Inverso: DROP PROCEDURE PROC_VAL_PERIODO_CONCILIACION;
-- -------------------------------------------------------------------------------------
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

COMMIT;


-- =====================================================================================
-- VERIFICACIÓN (correr a mano después del script)
-- =====================================================================================
-- Control de acentos: el mensaje tiene que decir "período" y "está" bien escritos.
-- SELECT V.RESULTADO, V.MENSAJE_ERROR
--   FROM PROC_VAL_PERIODO_CONCILIACION(NULL, NULL, NULL, NULL, NULL, NULL) V;
--   -- RESULTADO = 0 con 4 líneas de "Falta ..."
--
-- Un período cerrado cualquiera: tiene que rechazarlo con "El período está cerrado desde el ...".
-- SELECT FIRST 1 C.COD_CONCILIACION_BANCARIA, V.RESULTADO, V.MENSAJE_ERROR
--   FROM CONCILIACIONES_BANCARIAS C
--   LEFT JOIN PROC_VAL_PERIODO_CONCILIACION(C.COD_CONCILIACION_BANCARIA, C.COD_CUENTA_FONDO,
--     C.FECHA_EXTRACTO_DESDE, C.FECHA_EXTRACTO_HASTA, C.FECHA_PENDIENTE_DESDE, C.FECHA_PENDIENTE_HASTA) V ON 1 = 1
--  WHERE C.FECHA_CIERRE IS NOT NULL;
--
-- Webservice (después de bajar el formulario): tiene que devolver 1 fila con 6 parámetros y 1 vínculo.
-- SELECT M.COD_METODO_WEBSERVICE, M.NOMBRE,
--        (SELECT COUNT(*) FROM PARAMS_METODOS_WEBSERV P WHERE P.COD_METODO_WEBSERVICE = M.COD_METODO_WEBSERVICE) AS PARAMS,
--        (SELECT COUNT(*) FROM PROC_SIST_METODOS_WEBSERVICES S WHERE S.COD_METODO_WEBSERVICE = M.COD_METODO_WEBSERVICE
--            AND S.COD_PROCESO_SISTEMA = 1111210214) AS VINCULO_FORM
--   FROM METODOS_WEBSERVICES M WHERE M.NOMBRE = 'PROC_VAL_PERIODO_CONCILIACION';
--
-- Períodos abiertos que hoy NO se podrían volver a guardar por superposición (informativo):
-- SELECT C.COD_CONCILIACION_BANCARIA, C.NRO_CONCILIACION, C.COD_CUENTA_FONDO, V.MENSAJE_ERROR
--   FROM CONCILIACIONES_BANCARIAS C
--   LEFT JOIN PROC_VAL_PERIODO_CONCILIACION(C.COD_CONCILIACION_BANCARIA, C.COD_CUENTA_FONDO,
--     C.FECHA_EXTRACTO_DESDE, C.FECHA_EXTRACTO_HASTA, C.FECHA_PENDIENTE_DESDE, C.FECHA_PENDIENTE_HASTA) V ON 1 = 1
--  WHERE C.FECHA_CIERRE IS NULL AND V.RESULTADO = 0;


-- =====================================================================================
-- REVERSIÓN (solo si hay que volver atrás)
-- =====================================================================================
-- DROP PROCEDURE PROC_VAL_PERIODO_CONCILIACION;
-- COMMIT;
-- Si el formulario nuevo ya está bajado, sin el procedure no se puede guardar ningún período.
