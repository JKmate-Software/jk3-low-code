-- Change: fix-directo-reclamos-eventos-unidos-sa | Task: N/A | Base: desarrollo | Modo: manual | Aplicado: 2026-10-27
-- EVENTOS.COD_CLIENTE es una copia independiente de RECLAMOS.COD_CLIENTE (FK propia, sin cascada),
-- por eso no se actualizo solo cuando corrio corregir-cod-cliente-reclamos-unidos-sa.sql.
-- Dos correcciones:
--   A) 772 eventos que quedaron con el valor viejo (501829) de los tickets de UNIDOS SA ya corregidos.
--   B) Backfill general: 3080 eventos con COD_CLIENTE NULL cuyo COD_RECLAMO ya tiene cliente cargado.
-- Quedan sin tocar 44 eventos con COD_CLIENTE NULL que no tienen COD_RECLAMO (nada de donde completarlos).
-- Respaldo previo en BK20261027_EVENTOS_COD_CLIENTE (ver rollback/20261027-corregir-backfill-cod-cliente-eventos-rollback.sql).

CREATE TABLE BK20261027_EVENTOS_COD_CLIENTE (
    COD_EVENTO INTEGER NOT NULL PRIMARY KEY,
    COD_CLIENTE_ORIGINAL INTEGER
);

-- Grupo A: desactualizados por el fix de RECLAMOS de Unidos SA
INSERT INTO BK20261027_EVENTOS_COD_CLIENTE (COD_EVENTO, COD_CLIENTE_ORIGINAL)
SELECT e.COD_EVENTO, e.COD_CLIENTE
FROM EVENTOS e
JOIN RECLAMOS r ON r.COD_RECLAMO = e.COD_RECLAMO
WHERE e.COD_CLIENTE = 501829
  AND r.COD_USUARIO IN (10350, 10351, 15012);

UPDATE EVENTOS e
SET COD_CLIENTE = (
    SELECT r.COD_CLIENTE FROM RECLAMOS r WHERE r.COD_RECLAMO = e.COD_RECLAMO
)
WHERE e.COD_CLIENTE = 501829
  AND e.COD_RECLAMO IN (
    SELECT COD_RECLAMO FROM RECLAMOS WHERE COD_USUARIO IN (10350, 10351, 15012)
  );

-- Grupo B: backfill general de COD_CLIENTE NULL a partir del RECLAMO vinculado
INSERT INTO BK20261027_EVENTOS_COD_CLIENTE (COD_EVENTO, COD_CLIENTE_ORIGINAL)
SELECT e.COD_EVENTO, e.COD_CLIENTE
FROM EVENTOS e
JOIN RECLAMOS r ON r.COD_RECLAMO = e.COD_RECLAMO
WHERE e.COD_CLIENTE IS NULL
  AND r.COD_CLIENTE IS NOT NULL;

UPDATE EVENTOS e
SET COD_CLIENTE = (
    SELECT r.COD_CLIENTE FROM RECLAMOS r WHERE r.COD_RECLAMO = e.COD_RECLAMO
)
WHERE e.COD_CLIENTE IS NULL
  AND e.COD_RECLAMO IN (
    SELECT COD_RECLAMO FROM RECLAMOS WHERE COD_CLIENTE IS NOT NULL
  );
