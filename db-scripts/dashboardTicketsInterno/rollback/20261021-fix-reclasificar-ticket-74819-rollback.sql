-- Rollback de fix-reclasificar-ticket-74819.sql. Valor original de la fila antes del fix.

UPDATE DET_RECLAMOS_CLIENTES SET COD_RESULTADO_RECLAMO = 3 WHERE COD_RECLAMO = 74819 AND COD_MENSAJE_CLIENTE = 18455;
