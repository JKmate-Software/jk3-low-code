-- Change: flc-reordenar-estados-acciones-tickets | Task: 2.4 | Server: manual | Aplicado: 2026-10-21
-- PRESAPROTI ("Presupuesto Aprobado") = 6 (PRESUPUESTO APROBADO, ACTIVO=0) — leída por
-- PROC_APR_PRES_TICKET_PORTAL para el hito que inserta al aprobar un presupuesto de un ticket.
-- Repuntada a su equivalente activo (PRESUPUESTO APROBADO -> PARA AGENDAR, misma tabla de
-- equivalencias del change). No hay macro moderna equivalente para consolidar (a diferencia de
-- ESTRCLAUTG/TICKINICI, resuelto editando eventos/170421171-FORM_SCRIPTS.js de emisionreclamo para
-- que lea TICKINICI en vez de ESTRCLAUTG — ESTRCLAUTG queda sin uso, no se repunta).
-- Rollback: rollback/20261021-repuntar-macro-presaproti-rollback.sql
-- Verificado contra la base: PRESAPROTI=12.

UPDATE CONFIGURACION_GENERAL
SET VALOR_ENTERO = (SELECT COD_RESULTADO_RECLAMO FROM RESULTADOS_RECLAMOS WHERE DESCRIPCION = 'PARA AGENDAR' AND COD_ESTADO_RECLAMO = 2)
WHERE MACRO = 'PRESAPROTI';
