-- Change: apt-tarea-5963-cruce-recupero-iva-mayor | Task: 1.1 | Base: tepic-prod | Modo: firebird-clientes (execute-query) | Aplicado: 2026-11-25, con ok del desarrollador
-- Verificado: RDB$RELATION_TYPE = 5 (GTT ON COMMIT DELETE ROWS), 6 columnas, indices IX_TMP_CRUCES_REC_IVA_MOV e IX_TMP_CRUCES_REC_IVA_COMP.
-- Change: apt-tarea-5963-cruce-recupero-iva-mayor | Tarea JKmate #5963
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador.
--   Excepcion acordada hasta ~2026-12-01: se trabaja directo en tepic-prod; el desarrollador lo sube al
--   repositorio de migraciones al terminar.
-- Objeto nuevo (no existe en tepic-prod al 2026-11-25): tabla temporal global donde
--   PROC_LIST_CRUCE_RECUPERO_IVA materializa los lados del cruce de ambas cuentas (design.md D1).
--   CUENTA: 'C' = CLIENTES CONTADO (clave COD_MOVIMIENTO_FONDO), 'I' = IVA TRASLADADO (clave
--   COD_TALONARIO + NRO_COMPROBANTE). ORIGEN: 'R' = reporte, 'M' = mayor.
-- Inverso:
--   DROP INDEX IX_TMP_CRUCES_REC_IVA_COMP;
--   DROP INDEX IX_TMP_CRUCES_REC_IVA_MOV;
--   DROP TABLE TMP_CRUCES_RECUPERO_IVA;
--   (despues de borrar PROC_LIST_CRUCE_RECUPERO_IVA, que depende de la tabla)

CREATE GLOBAL TEMPORARY TABLE TMP_CRUCES_RECUPERO_IVA (
  CUENTA CHAR(1) NOT NULL,
  COD_MOVIMIENTO_FONDO INTEGER,
  COD_TALONARIO INTEGER,
  NRO_COMPROBANTE VARCHAR(60),
  ORIGEN CHAR(1) NOT NULL,
  IMPORTE DECIMAL(18,3) NOT NULL
) ON COMMIT DELETE ROWS;

CREATE INDEX IX_TMP_CRUCES_REC_IVA_MOV ON TMP_CRUCES_RECUPERO_IVA (COD_MOVIMIENTO_FONDO);

CREATE INDEX IX_TMP_CRUCES_REC_IVA_COMP ON TMP_CRUCES_RECUPERO_IVA (COD_TALONARIO, NRO_COMPROBANTE);
