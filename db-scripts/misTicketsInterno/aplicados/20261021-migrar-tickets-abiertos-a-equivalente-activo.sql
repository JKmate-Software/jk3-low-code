-- Change: flc-reordenar-estados-acciones-tickets | Task: 4.2 | Server: manual | Aplicado: 2026-10-21
-- Migra cada ticket ABIERTO (estado derivado sin FINALIZADO=1) cuyo último hito en
-- DET_RECLAMOS_CLIENTES (FECHA_ORDEN máximo por COD_RECLAMO) tiene uno de los 7 resultados legacy,
-- a su equivalente activo. UPDATE set-based sobre esa misma fila: no inserta un hito nuevo, no toca
-- FECHA_ORDEN (mismo patrón ya validado en flc-estados-accionables-tickets, ver design.md §3).
--
-- Snapshot real relevado el 2026-10-21 (antes de aplicar): de los 6 resultados legacy "abiertos",
-- 2 tenían tickets abiertos: AGENDADO (cod 9): 4 tickets -> EN GESTIÓN (14); INICIADO (cod 3):
-- 2 tickets -> PARA REVISAR (11). Verificado DESPUÉS de aplicar: EN GESTIÓN pasó de 1259 a 1263
-- (+4), PARA REVISAR de 1 a 3 (+2); 0 tickets abiertos en resultado ACTIVO=0.
--
-- CERRADO (cod 102) quedó FUERA de este UPDATE a propósito: su ESTADO padre (FINALIZADO, cod 3)
-- tiene FINALIZADO=1 — por construcción, ningún ticket con último resultado CERRADO puede ser
-- "abierto".
--
-- SIN ROLLBACK FILA POR FILA: este script se ejecutó (por el desarrollador, manual) antes de que se
-- generara el respaldo de (COD_RECLAMO, COD_MENSAJE_CLIENTE, COD_RESULTADO_RECLAMO) original — error
-- de proceso del agente, corregido en el encabezado de pendientes/ originales de este mismo change
-- para que no se repita (el respaldo se genera y se muestra junto al script ANTES de pedir
-- confirmación, nunca como paso manual aparte). En DESARROLLO se acepta sin rollback (6 tickets,
-- reclasificación de datos legacy, riesgo bajo, confirmado por el desarrollador). Si este mismo
-- script se replica en otro entorno (producción), el respaldo DEBE generarse antes de ejecutar.

UPDATE DET_RECLAMOS_CLIENTES D
SET D.COD_RESULTADO_RECLAMO = CASE D.COD_RESULTADO_RECLAMO
  WHEN 3  THEN 11  -- INICIADO -> PARA REVISAR
  WHEN 10 THEN 11  -- PENDIENTE DE ANALISIS -> PARA REVISAR
  WHEN 2  THEN 14  -- EN TRÁMITE genérico -> EN GESTIÓN
  WHEN 4  THEN 14  -- INICIADO Y EN TRÁMITE -> EN GESTIÓN
  WHEN 9  THEN 14  -- AGENDADO -> EN GESTIÓN
  WHEN 6  THEN 12  -- PRESUPUESTO APROBADO -> PARA AGENDAR
END
WHERE D.COD_RESULTADO_RECLAMO IN (3, 10, 2, 4, 9, 6)
AND D.FECHA_ORDEN = (
  SELECT MAX(D2.FECHA_ORDEN) FROM DET_RECLAMOS_CLIENTES D2 WHERE D2.COD_RECLAMO = D.COD_RECLAMO
);
