-- Change: flc-estados-accionables-tickets | Task: fix-post-implementacion (TICKINICI) | Server: manual | Aplicado: 2026-10-21
-- Change: flc-estados-accionables-tickets | Fix post-implementación (no estaba en tasks.md original)
-- Hallazgo: el change consolidó los ESTADOS/RESULTADOS viejos y migró los tickets activos
-- existentes a EN GESTIÓN, pero nunca actualizó el punto de ALTA de tickets nuevos. La macro
-- TICKINICI (mismo mecanismo que TICKCIERRE/TICKFACT/COLREVISAR) seguía apuntando al RESULTADO
-- viejo "INICIADO" (3) -- el estado que este change declaró muerto (VISIBLE_FILTRO=0) -- por lo
-- que tickets nuevos seguían naciendo invisibles para los badges de misTicketsInterno y el cliente
-- seguía viendo el estado "INICIADO" que se suponía consolidado en "EN TRÁMITE".
-- Confirmado con el ticket 74819 (creado 2026-10-21, COD_RESULTADO_RECLAMO=3 heredado de esta macro).

UPDATE CONFIGURACION_GENERAL SET VALOR_ENTERO = 11 WHERE MACRO = 'TICKINICI';
