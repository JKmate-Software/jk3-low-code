-- Change: dreg-importar-cartola-lineas-al-pie | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-04
-- 05 - EX_CARTOLA_FECHA_INVALIDA (excepción nueva). Base destino: DESARROLLO.
-- La lanza PRV_LEER_LINEAS_CARTOLA cuando una celda de fecha no tiene el formato del archivo.
-- Inverso: DROP EXCEPTION EX_CARTOLA_FECHA_INVALIDA; (después de restaurar el lector desde rollback/)

CREATE OR ALTER EXCEPTION EX_CARTOLA_FECHA_INVALIDA 'La fecha de una línea de la cartola no tiene el formato del archivo';
