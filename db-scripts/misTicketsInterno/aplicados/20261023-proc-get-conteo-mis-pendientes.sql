-- Change: flcd-solapa-mis-pendientes | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-23
-- Change: flcd-solapa-mis-pendientes | Task: 1.1
-- Rollback: CREATE nuevo, no lleva archivo aparte (ver db-scripts/README.md) -- para revertir:
--   DROP PROCEDURE PROC_GET_CONTEO_MIS_PENDIENTES;
--
-- Motivo: la solapa "Mis pendientes" de abm/misTicketsInterno necesita 5 cantidades + 2 datos de
-- contexto, todos calculados sobre el usuario logueado (P_COD_USUARIO_RESPONSABLE, nunca el valor
-- del combo select-responsable) y con los mismos filtros "de servidor" que ya recibe
-- PROC_GET_TICKETS_ADMIN_PORTAL (cliente, prioridad, tipo, nro de ticket, fechas, agendado a) para
-- que el número de cada card coincida con la grilla. El texto libre de "Buscar" no es parámetro de
-- ningún procedure de este formulario (filtra la grilla ya renderizada, client-side) y por lo tanto
-- tampoco es parámetro de este procedure -- igual que PROC_GET_CONTEO_BANDEJAS tampoco lo recibe.
--
-- Reusa el mismo patrón de "último detalle por reclamo" (NOT EXISTS + PLAN explícito) que ya usan
-- PROC_GET_TICKETS_ADMIN_PORTAL y PROC_GET_CONTEO_BANDEJAS -- sin el PLAN explícito este NOT EXISTS
-- queda colgado en producción con el volumen real de DET_RECLAMOS_CLIENTES.
--
-- Reglas de negocio (ver openspec/changes/flcd-solapa-mis-pendientes/specs/mis_tickets_interno/mis-pendientes/spec.md):
--   - Abierto = ESTADOS_RECLAMOS.FINALIZADO = 0 del estado del último resultado (por código, nunca
--     por el texto ESTADO/DESCRIPCION -- el catálogo está en migración).
--   - En gestión: último COD_RESULTADO_RECLAMO = 14 (mismo código que la bandeja de equipo "En
--     gestión").
--   - Agenda de hoy: TIENE_AGENDA_ACTIVA = 1 y AGENDA_FECHA cayendo hoy -- mismos 2 campos/criterio
--     que ya devuelve PROC_GET_TICKETS_ADMIN_PORTAL para la columna Agenda de la grilla.
--   - Sin movimiento +7 días: FECHA_ORDEN del último hito < CURRENT_TIMESTAMP - 7 (mismo cálculo que
--     PROC_GET_CONTEO_BANDEJAS), EXCLUYENDO los tickets cuyo último resultado está en {8, 19, 17}
--     (mismo conjunto que agrupa la bandeja de equipo "Esperando al cliente": 8/19 son "Esperando su
--     respuesta", 17 es "Esperando confirmación de cierre").
--   - Finalizados este mes: último COD_RESULTADO_RECLAMO en {5, 16} (mismo conjunto que la bandeja de
--     equipo "Finalizados") cuyo FECHA_ORDEN cae en el mes en curso -- proxy de "fecha de cierre", no
--     existe un campo propio en RECLAMOS (mismo proxy que ya usa este formulario para "orden por
--     fecha de cierre más reciente" en Cerrados).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_CONTEO_MIS_PENDIENTES (
    P_COD_USUARIO_RESPONSABLE INTEGER,
    P_COD_CLIENTE INTEGER,
    P_PRIORIDAD VARCHAR(15),
    P_TIPO_SISTEMA VARCHAR(7),
    P_NRO_TICKET INTEGER,
    P_FECHA_DESDE TIMESTAMP,
    P_FECHA_HASTA TIMESTAMP,
    P_FECHA_AGENDA DATE,
    P_AGENDADO_A INTEGER
)
RETURNS (
    CANT_ASIGNADOS INTEGER,
    CANT_EN_GESTION INTEGER,
    CANT_AGENDA_HOY INTEGER,
    PROXIMA_AGENDA_HOY TIMESTAMP,
    CANT_SIN_MOVIMIENTO INTEGER,
    DIAS_ANTIGUO_SIN_MOVIMIENTO INTEGER,
    CANT_FINALIZADOS_MES INTEGER
)
AS
BEGIN
  WITH MIS_HITOS AS (
    SELECT
      D.COD_RECLAMO,
      D.COD_RESULTADO_RECLAMO,
      D.FECHA_ORDEN,
      ER.FINALIZADO AS ESTADO_FINALIZADO,
      IIF(EXISTS (
        SELECT 1 FROM MIG_TICKET_AGENDA A
        WHERE A.COD_TICKET = R.COD_RECLAMO
          AND A.FECHA_HORA_ANULACION IS NULL
      ), 1, 0) AS TIENE_AGENDA_ACTIVA,
      (SELECT FIRST 1 E.FECHA_EVENTO
       FROM EVENTOS E
       WHERE E.COD_RECLAMO = R.COD_RECLAMO
       ORDER BY E.FECHA_EVENTO DESC) AS AGENDA_FECHA
    FROM RECLAMOS R
    JOIN DET_RECLAMOS_CLIENTES D
      ON D.COD_RECLAMO = R.COD_RECLAMO
    JOIN RESULTADOS_RECLAMOS RR
      ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
    JOIN ESTADOS_RECLAMOS ER
      ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
    WHERE D.COD_USUARIO_DESTINO = :P_COD_USUARIO_RESPONSABLE
      AND (:P_COD_CLIENTE IS NULL OR R.COD_CLIENTE = :P_COD_CLIENTE)
      AND (:P_NRO_TICKET IS NULL OR R.COD_RECLAMO = :P_NRO_TICKET)
      AND (:P_PRIORIDAD IS NULL OR :P_PRIORIDAD = '' OR R.PRIORIDAD = :P_PRIORIDAD)
      AND (:P_TIPO_SISTEMA IS NULL OR :P_TIPO_SISTEMA = '' OR R.TIPO_SISTEMA = :P_TIPO_SISTEMA)
      AND (:P_FECHA_DESDE IS NULL OR D.FECHA_ORDEN >= :P_FECHA_DESDE)
      AND (:P_FECHA_HASTA IS NULL OR D.FECHA_ORDEN <= :P_FECHA_HASTA)
      AND (:P_FECHA_AGENDA IS NULL OR EXISTS (
        SELECT 1 FROM EVENTOS EA
        WHERE EA.COD_RECLAMO = R.COD_RECLAMO
          AND CAST(EA.FECHA_EVENTO AS DATE) = :P_FECHA_AGENDA
      ))
      AND (:P_AGENDADO_A IS NULL OR EXISTS (
        SELECT 1 FROM EVENTOS EAG
        JOIN AGENDA_EVENTOS AEAG ON AEAG.COD_AGENDA_EVENTO = EAG.COD_AGENDA
        WHERE EAG.COD_RECLAMO = R.COD_RECLAMO
          AND AEAG.COD_USUARIO = :P_AGENDADO_A
      ))
      AND NOT EXISTS (
        SELECT 1
        FROM DET_RECLAMOS_CLIENTES D2
        WHERE D2.COD_RECLAMO = D.COD_RECLAMO
          AND (
               D2.FECHA_ORDEN > D.FECHA_ORDEN
            OR (
                 D2.FECHA_ORDEN = D.FECHA_ORDEN
             AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE
               )
              )
        PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES))
      )
    PLAN JOIN (
      D INDEX (IDX_DET_RECLAMOS_CLIENTES_FECHA),
      R INDEX (PK_RECLAMOS),
      RR INDEX (PK_RESULTADO_RECLAMOS),
      ER INDEX (PK_ESTADOS_RECLAMOS)
    )
  )
  SELECT
    COUNT(CASE WHEN ESTADO_FINALIZADO = 0 THEN 1 END),

    COUNT(CASE WHEN ESTADO_FINALIZADO = 0
                AND COD_RESULTADO_RECLAMO = 14 THEN 1 END),

    COUNT(CASE WHEN ESTADO_FINALIZADO = 0
                AND TIENE_AGENDA_ACTIVA = 1
                AND CAST(AGENDA_FECHA AS DATE) = CURRENT_DATE THEN 1 END),

    MIN(CASE WHEN ESTADO_FINALIZADO = 0
              AND TIENE_AGENDA_ACTIVA = 1
              AND CAST(AGENDA_FECHA AS DATE) = CURRENT_DATE THEN AGENDA_FECHA END),

    COUNT(CASE WHEN ESTADO_FINALIZADO = 0
                AND FECHA_ORDEN < CURRENT_TIMESTAMP - 7
                AND COD_RESULTADO_RECLAMO NOT IN (8, 19, 17) THEN 1 END),

    MAX(CASE WHEN ESTADO_FINALIZADO = 0
              AND FECHA_ORDEN < CURRENT_TIMESTAMP - 7
              AND COD_RESULTADO_RECLAMO NOT IN (8, 19, 17)
             THEN CAST(FLOOR(CURRENT_TIMESTAMP - FECHA_ORDEN) AS INTEGER) END),

    COUNT(CASE WHEN COD_RESULTADO_RECLAMO IN (5, 16)
                AND EXTRACT(YEAR FROM FECHA_ORDEN) = EXTRACT(YEAR FROM CURRENT_DATE)
                AND EXTRACT(MONTH FROM FECHA_ORDEN) = EXTRACT(MONTH FROM CURRENT_DATE) THEN 1 END)
  FROM MIS_HITOS
  INTO
    :CANT_ASIGNADOS,
    :CANT_EN_GESTION,
    :CANT_AGENDA_HOY,
    :PROXIMA_AGENDA_HOY,
    :CANT_SIN_MOVIMIENTO,
    :DIAS_ANTIGUO_SIN_MOVIMIENTO,
    :CANT_FINALIZADOS_MES;

  SUSPEND;
END
^

SET TERM ; ^
