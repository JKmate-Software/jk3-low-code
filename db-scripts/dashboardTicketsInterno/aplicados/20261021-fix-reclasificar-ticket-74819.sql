-- Change: flc-estados-accionables-tickets | Task: fix-post-implementacion (ticket 74819) | Server: manual | Aplicado: 2026-10-21
-- Change: flc-estados-accionables-tickets | Fix post-implementación (no estaba en tasks.md original)
-- Reclasifica puntualmente el ticket 74819 (creado 2026-10-21, cayó en RESULTADO viejo "INICIADO"
-- por la macro TICKINICI desactualizada -- ver fix-macro-tickinici.sql) a "PARA REVISAR" (11), para
-- que aparezca en el badge correspondiente de misTicketsInterno. Ya estaba corregido el único hito
-- del reclamo (COD_MENSAJE_CLIENTE=18455, confirmado por consulta de solo lectura).

UPDATE DET_RECLAMOS_CLIENTES SET COD_RESULTADO_RECLAMO = 11 WHERE COD_RECLAMO = 74819 AND COD_MENSAJE_CLIENTE = 18455;
