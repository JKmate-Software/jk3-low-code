-- Change: apt-tarea-5963-fix-iva-criptas-migradas | Task: 1.1 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-23
-- Change: apt-tarea-5963-fix-iva-criptas-migradas | Tarea JKmate #5963
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador.
--   Excepcion acordada hasta ~2026-12-01 (recupero de IVA): se trabaja directo en tepic-prod.
--   Objeto TEMPORAL del change (design.md D9): se borra al validar el resultado (tasks.md 5.2), no se
--   sube al repositorio de migraciones ni se replica en DESARROLLO.
-- Objeto nuevo (no existe en tepic-prod al 2026-11-23): respaldo de los valores originales de cabecera,
--   renglones y descuentos que corrige PROC_FIX_IVA_CRIPTAS_MIGRADAS (design.md D3).
-- Inverso (despues de borrar PROC_FIX_IVA_CRIPTAS_MIGRADAS, que depende de la tabla, y solo si ya no hace
--   falta el rollback de los datos):
--   DROP TABLE RESPALDOS_FIX_IVA_CRIPTAS;

CREATE TABLE RESPALDOS_FIX_IVA_CRIPTAS (
  TABLA_ORIGEN VARCHAR(31) NOT NULL,
  COD_TALONARIO INTEGER NOT NULL,
  NRO_COMPROBANTE CHAR(15) NOT NULL,
  ORDEN INTEGER NOT NULL,
  FECHA_HORA_RESPALDO TIMESTAMP NOT NULL,
  CONDICION_IMPUESTO VARCHAR(10),
  NETO DECIMAL(18,3),
  NO_GRAVADO DECIMAL(18,3),
  EXENTO DECIMAL(18,3),
  IVA DECIMAL(18,3),
  IVA_DISCRIMINADO DECIMAL(18,3),
  IVA_NO_DISCRIMINADO DECIMAL(18,3),
  TOTAL DECIMAL(18,3),
  NETO_CALC DECIMAL(18,3),
  IVA_CALC DECIMAL(18,3),
  CONSTRAINT PK_RESPALDOS_FIX_IVA_CRIPTAS PRIMARY KEY (TABLA_ORIGEN, COD_TALONARIO, NRO_COMPROBANTE, ORDEN, FECHA_HORA_RESPALDO)
);
