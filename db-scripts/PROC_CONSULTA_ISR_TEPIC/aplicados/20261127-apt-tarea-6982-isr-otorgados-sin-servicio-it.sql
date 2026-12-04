-- Change: apt-tarea-6982-isr-otorgados-sin-servicio-it | Task: 2.1 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-27
-- Change: apt-tarea-6982-isr-otorgados-sin-servicio-it
-- Tarea JKmate #6982 | Ticket JKmate #72215
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"). NO es DESARROLLO.
-- Corrección de datos pedida por IT de TEPIC (2026-11-26): estos contratos
-- tienen que quedar como en Intelisis, es decir "No Otorgado".
--   CEN6084 -> 130855 (SERV-0007), 130856 (ATAU-4400)
--   CEN6364 -> 132905 (SERV-0007)
--   CEN7134 -> 140713 (ATAU-4200)
-- 3 = Otorgado, 2 = No Otorgado (ESTADOS_OTORGAMIENTOS).
-- Filas esperadas: 4. Si afecta menos, alguien cambió el estado después del respaldo: revisar.
-- Rollback: rollback/apt-tarea-6982-isr-otorgados-sin-servicio-it-rollback.sql

UPDATE CONTRATOS
   SET COD_ESTADO_OTORGAMIENTO = 2
 WHERE COD_CONTRATO IN (130855, 130856, 132905, 140713)
   AND COD_ESTADO_OTORGAMIENTO = 3;
