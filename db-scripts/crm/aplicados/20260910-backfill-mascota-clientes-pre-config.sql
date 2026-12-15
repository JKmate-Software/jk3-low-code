-- Change: dm-mascota-clientes-pre-config-sync
-- Backfill de datos: corrige retroactivamente los CLIENTES ya confirmados cuyo
-- PRE_CONFIG_CLIENTE tiene datos de mascota (tipo/raza) que nunca se reflejaron en
-- CLIENTES, porque PROC_ACT_CLIENTES_PRE_CONFIG no los sincronizaba (ver
-- act-clientes-pre-config-sync-mascota.sql, en esta misma carpeta, para el fix del
-- procedure -- aplicar ese script ANTES que este, si todavia no se aplico).
--
-- Criterio (confirmado con el desarrollador, generico -- no depende de datos
-- puntuales de ninguna base): PRE_CONFIG_CLIENTE.COD_CLIENTE NO es un puente
-- confiable hacia CLIENTES -- PROC_ACT_CLIENTES_PRE_CONFIG solo lo sincroniza en la
-- rama de alta de cliente nuevo (UPDATE PRE_CONFIG_CLIENTE SET COD_CLIENTE = ...);
-- en la rama de cliente ya existente nunca se escribe, asi que suele quedar
-- distinto/desactualizado. El puente real es CONFIG_CUOTA_PER_CLIENTES, que
-- resuelve (COD_CONFIGURACION, ORDEN) -> COD_CLIENTE -- el mismo camino que ya usan
-- PROC_GET_MASC_X_CERTI y PROC_GET_DATOS_REPORT_MASC para leer estos datos.
--
-- Entonces: join PRE_CONFIG_CLIENTE (P) -> CONFIG_CUOTA_PER_CLIENTES (C) por
-- (COD_CONFIGURACION, ORDEN), y de ahi C.COD_CLIENTE = CLIENTES.COD_CLIENTE. Con
-- COD_TIPO_MASCOTA y/o COD_RAZA_MASCOTA cargados en PRE_CONFIG_CLIENTE, y
-- CLIENTES.ES_MASCOTA todavia no en 1. Preserva (COALESCE) cualquier dato que
-- CLIENTES ya tuviera cargado por otra via -- nunca lo pisa.
--
-- NOTA: un mismo COD_CLIENTE puede tener mas de una fila de PRE_CONFIG_CLIENTE con
-- datos de mascota (reconfiguraciones/contratos distintos del mismo cliente). Para
-- esos casos se toma la fila con el COD_CONFIGURACION mas alto (asumido como la mas
-- reciente, no hay columna de fecha en PRE_CONFIG_CLIENTE) -- revisar este supuesto
-- con el desarrollador si la base destino tiene casos asi.
--
-- NOTA: no se filtra CONFIG_CUOTA_PER_CLIENTES.FECHA_SALIDA (a diferencia de
-- PROC_GET_MASC_X_CERTI/PROC_GET_DATOS_REPORT_MASC, que solo muestran beneficiarios
-- activos) -- este backfill corrige el dato historico de CLIENTES, no la membresia
-- vigente de un contrato puntual. Revisar con el desarrollador si en cambio conviene
-- excluir bajas.
--
-- IMPORTANTE: este script NO se ejecuta automaticamente. Requiere confirmacion
-- explicita del desarrollador y se aplica manualmente contra la base. Ver
-- db-scripts/README.md.

-- ============================================================================
-- Paso 1 (recomendado, solo lectura): correr esto ANTES del UPDATE de abajo para
-- dimensionar el impacto en la base destino y detectar el caso de riesgo anotado
-- en design.md: filas donde CLIENTES.ES_MASCOTA ya esta en 0 explicito (no NULL) --
-- revisar con el desarrollador si corresponde tocarlas antes de seguir.
-- ============================================================================

SELECT COUNT(*) AS TOTAL_A_CORREGIR
FROM CLIENTES CL
WHERE EXISTS (
  SELECT 1
  FROM CONFIG_CUOTA_PER_CLIENTES C
  INNER JOIN PRE_CONFIG_CLIENTE P
    ON P.COD_CONFIGURACION = C.COD_CONFIGURACION AND P.ORDEN = C.ORDEN
  WHERE C.COD_CLIENTE = CL.COD_CLIENTE
  AND (P.COD_TIPO_MASCOTA IS NOT NULL OR P.COD_RAZA_MASCOTA IS NOT NULL)
)
AND COALESCE(CL.ES_MASCOTA, 0) <> 1;

-- SELECT COUNT(*) AS CON_ES_MASCOTA_CERO_EXPLICITO
-- FROM CLIENTES CL
-- WHERE EXISTS (
--   SELECT 1
--   FROM CONFIG_CUOTA_PER_CLIENTES C
--   INNER JOIN PRE_CONFIG_CLIENTE P
--     ON P.COD_CONFIGURACION = C.COD_CONFIGURACION AND P.ORDEN = C.ORDEN
--   WHERE C.COD_CLIENTE = CL.COD_CLIENTE
--   AND (P.COD_TIPO_MASCOTA IS NOT NULL OR P.COD_RAZA_MASCOTA IS NOT NULL)
-- )
-- AND CL.ES_MASCOTA = 0;

-- ============================================================================
-- Paso 2: el UPDATE de backfill en si
-- ============================================================================

UPDATE CLIENTES CL
SET
  CL.ES_MASCOTA = 1,
  CL.COD_TIPO_MASCOTA = COALESCE(CL.COD_TIPO_MASCOTA, (
    SELECT FIRST 1 P.COD_TIPO_MASCOTA
    FROM CONFIG_CUOTA_PER_CLIENTES C
    INNER JOIN PRE_CONFIG_CLIENTE P
      ON P.COD_CONFIGURACION = C.COD_CONFIGURACION AND P.ORDEN = C.ORDEN
    WHERE C.COD_CLIENTE = CL.COD_CLIENTE
    AND (P.COD_TIPO_MASCOTA IS NOT NULL OR P.COD_RAZA_MASCOTA IS NOT NULL)
    ORDER BY C.COD_CONFIGURACION DESC
  )),
  CL.COD_RAZA_MASCOTA = COALESCE(CL.COD_RAZA_MASCOTA, (
    SELECT FIRST 1 P.COD_RAZA_MASCOTA
    FROM CONFIG_CUOTA_PER_CLIENTES C
    INNER JOIN PRE_CONFIG_CLIENTE P
      ON P.COD_CONFIGURACION = C.COD_CONFIGURACION AND P.ORDEN = C.ORDEN
    WHERE C.COD_CLIENTE = CL.COD_CLIENTE
    AND (P.COD_TIPO_MASCOTA IS NOT NULL OR P.COD_RAZA_MASCOTA IS NOT NULL)
    ORDER BY C.COD_CONFIGURACION DESC
  )),
  CL.COLOR_MASCOTA = COALESCE(CL.COLOR_MASCOTA, (
    SELECT FIRST 1 P.COLOR_MASCOTA
    FROM CONFIG_CUOTA_PER_CLIENTES C
    INNER JOIN PRE_CONFIG_CLIENTE P
      ON P.COD_CONFIGURACION = C.COD_CONFIGURACION AND P.ORDEN = C.ORDEN
    WHERE C.COD_CLIENTE = CL.COD_CLIENTE
    AND (P.COD_TIPO_MASCOTA IS NOT NULL OR P.COD_RAZA_MASCOTA IS NOT NULL)
    ORDER BY C.COD_CONFIGURACION DESC
  ))
WHERE EXISTS (
  SELECT 1
  FROM CONFIG_CUOTA_PER_CLIENTES C
  INNER JOIN PRE_CONFIG_CLIENTE P
    ON P.COD_CONFIGURACION = C.COD_CONFIGURACION AND P.ORDEN = C.ORDEN
  WHERE C.COD_CLIENTE = CL.COD_CLIENTE
  AND (P.COD_TIPO_MASCOTA IS NOT NULL OR P.COD_RAZA_MASCOTA IS NOT NULL)
)
AND COALESCE(CL.ES_MASCOTA, 0) <> 1;
