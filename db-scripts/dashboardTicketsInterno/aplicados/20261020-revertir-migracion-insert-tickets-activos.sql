-- Change: flc-estados-accionables-tickets | Task: 4.1 (revierte 20261020-migrar-tickets-activos-a-en-gestion.sql) | Server: manual | Aplicado: 2026-10-20
-- Motivo: insertar un hito nuevo por ticket pisaba FECHA_ORDEN a "ahora", reseteando métricas de
-- antigüedad/staleness (ej. "tickets sin movimiento" de PROC_GET_DASH_TICKETS_ADMIN) para los 1259
-- tickets migrados, aunque no tuvieron ninguna interacción real -- además de sumar 1259 mensajes
-- "fantasma" atribuidos a COD_USUARIO=22 sin que haya tocado esos tickets. Se reemplaza por un
-- UPDATE directo sobre COD_RESULTADO_RECLAMO del último hito existente (ver
-- migrar-tickets-activos-a-en-gestion-update.sql), que no toca FECHA_ORDEN ni MENSAJES_CLIENTES.
-- Verificado antes de escribir este script: los 1259 hitos insertados siguen siendo el último hito
-- de su reclamo (ninguno fue superado por actividad más nueva desde que se aplicó la migración).
-- DELETE FROM MENSAJES_CLIENTES cascada a DET_RECLAMOS_CLIENTES
-- (FK_DET_RECLAMOS_CLIENTE1 ... ON DELETE CASCADE) -- no hace falta un DELETE aparte en esa tabla.
-- No lleva rollback aparte: es la reversión de un INSERT de datos (no DDL), y el script que
-- reemplaza (migrar-tickets-activos-a-en-gestion-update.sql) deja los 1259 tickets en el mismo
-- resultado final (EN GESTIÓN) que tenían tras el script que este revierte.

DELETE FROM MENSAJES_CLIENTES
WHERE COD_USUARIO = 22
  AND MENSAJE CONTAINING 'Migración automática (flc-estados-accionables-tickets)';
