-- Change: flc-estados-accionables-tickets | Task: 6.x (badges dinámicos de misTicketsInterno) | Server: manual | Aplicado: 2026-10-20
-- Agrega VISIBLE_FILTRO/ORDEN_FILTRO a ESTADOS_RECLAMOS para que los badges de filtro de
-- misTicketsInterno se armen dinámicamente desde la BD (PROC_GET_ESTADOS_FILTRO), en vez de
-- depender del `badgeMap` estático de plataforma (no localizable en este checkout -- ver tasks.md)
-- + 2 badges obsoletos (INICIADO/INICIADO Y EN TRÁMITE, que ya no se asignan a tickets nuevos tras
-- la consolidación de este change).
-- VISIBLE_FILTRO=1 marca los estados que deben mostrarse como badge; ORDEN_FILTRO fija su posición.
-- Resuelve por ESTADO (texto) UNA SOLA VEZ, acá, al setear el catálogo -- a partir de ahora el
-- código (la SP, el JS) lee las columnas, nunca vuelve a comparar texto.
-- DESTRUCTIVO sobre un objeto existente (ALTER TABLE ADD COLUMN) -> rollback en
-- rollback/alta-columnas-filtro-estados-reclamos-rollback.sql. No destructivo sobre datos (columnas
-- nuevas, nullable, ninguna fila existente pierde información).

ALTER TABLE ESTADOS_RECLAMOS ADD VISIBLE_FILTRO SMALLINT;
ALTER TABLE ESTADOS_RECLAMOS ADD ORDEN_FILTRO INTEGER;

UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 1, ORDEN_FILTRO = 1 WHERE ESTADO = 'EN TRÁMITE';
UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 1, ORDEN_FILTRO = 2 WHERE ESTADO = 'PENDIENTE';
UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 1, ORDEN_FILTRO = 3 WHERE ESTADO = 'PRESUPUESTO APROBADO';
UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 1, ORDEN_FILTRO = 4 WHERE ESTADO = 'AGENDADO';
UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 1, ORDEN_FILTRO = 5 WHERE ESTADO = 'PENDIENTE DE CONFIRMACIÓN DEL CLIENTE';
UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 1, ORDEN_FILTRO = 6 WHERE ESTADO = 'FINALIZADO';
UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 1, ORDEN_FILTRO = 7 WHERE ESTADO = 'CANCELADO';
UPDATE ESTADOS_RECLAMOS SET VISIBLE_FILTRO = 0 WHERE ESTADO IN ('INICIADO', 'INICIADO Y EN TRÁMITE');
