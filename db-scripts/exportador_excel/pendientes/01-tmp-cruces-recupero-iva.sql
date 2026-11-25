-- Change: apt-tarea-5963-cruce-recupero-iva-mayor | Tarea JKmate #5963
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador.
--   Excepcion acordada hasta ~2026-12-01: se trabaja directo en tepic-prod; el desarrollador lo sube al
--   repositorio de migraciones al terminar.
-- Objeto nuevo (no existe en tepic-prod al 2026-11-21): tabla temporal global donde
--   PROC_LIST_CRUCE_RECUPERO_IVA materializa ambos lados del cruce (design.md D1).
-- Inverso:
--   DROP INDEX IX_TMP_CRUCES_REC_IVA_MOV;
--   DROP TABLE TMP_CRUCES_RECUPERO_IVA;
--   (despues de borrar PROC_LIST_CRUCE_RECUPERO_IVA, que depende de la tabla)

CREATE GLOBAL TEMPORARY TABLE TMP_CRUCES_RECUPERO_IVA (
  COD_MOVIMIENTO_FONDO INTEGER,
  ORIGEN CHAR(1) NOT NULL,
  IMPORTE DECIMAL(18,3) NOT NULL
) ON COMMIT DELETE ROWS;

CREATE INDEX IX_TMP_CRUCES_REC_IVA_MOV ON TMP_CRUCES_RECUPERO_IVA (COD_MOVIMIENTO_FONDO);
