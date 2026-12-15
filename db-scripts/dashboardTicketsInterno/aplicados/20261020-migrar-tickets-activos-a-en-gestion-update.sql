-- Change: flc-estados-accionables-tickets | Task: 4.1 (reemplaza 20261020-migrar-tickets-activos-a-en-gestion.sql,
-- revertido por 20261020-revertir-migracion-insert-tickets-activos.sql) | Server: manual | Aplicado: 2026-10-20
-- Migración de ~1180 tickets activos con resultado viejo (EN TRÁMITE genérico, INICIADO,
-- INICIADO Y EN TRÁMITE, A PRESUPUESTAR) a EN GESTIÓN.
-- Cambio de criterio respecto al script original (confirmado con el desarrollador): UPDATE directo
-- de COD_RESULTADO_RECLAMO sobre la fila del ÚLTIMO hito existente de cada reclamo, en vez de
-- insertar un hito nuevo -- no toca FECHA_ORDEN (preserva la antigüedad real del ticket para
-- métricas de staleness como "tickets sin movimiento") ni MENSAJES_CLIENTES (no suma mensajes
-- atribuidos a un usuario que no tocó el ticket). Es un UPDATE set-based genuino (una sola
-- sentencia, sin cursor): no genera ningún COD_MENSAJE_CLIENTE nuevo, así que no hay necesidad de
-- correlacionar un GEN_ID entre dos tablas como en el enfoque anterior.
-- Resuelve 'EN GESTIÓN' por subquery, no hardcodeado, para que este mismo script sirva igual al
-- replicarlo en producción.
-- Filas de catálogo ya corregidas por los fixes previos de esta tarea: RESULTADOS_RECLAMOS 18
-- ('A PRESUPUESTAR') bajo COD_ESTADO_RECLAMO=2 (EN TRÁMITE) -- debe correr después de ese fix (ya
-- aplicado). El filtro de abajo matchea por DESCRIPCION, no depende del estado padre.
-- UPDATE sobre datos existentes (DET_RECLAMOS_CLIENTES) -> rollback con el valor original de
-- COD_RESULTADO_RECLAMO de cada una de las 1259 filas afectadas, respaldado ANTES de este UPDATE en
-- rollback/20261020-migrar-tickets-activos-a-en-gestion-update-rollback.sql.
-- Resultado real al aplicar en DESARROLLO: 1259 filas actualizadas (verificado por lectura:
-- FECHA_ORDEN preservada, rango 2018-07-24 a 2026-10-14, no reseteada a la fecha de aplicación).

UPDATE DET_RECLAMOS_CLIENTES D
SET COD_RESULTADO_RECLAMO = (
  SELECT COD_RESULTADO_RECLAMO FROM RESULTADOS_RECLAMOS WHERE DESCRIPCION = 'EN GESTIÓN'
)
WHERE D.COD_RESULTADO_RECLAMO IN (
    SELECT RR.COD_RESULTADO_RECLAMO
    FROM RESULTADOS_RECLAMOS RR
    WHERE RR.DESCRIPCION IN ('EN TRÁMITE', 'INICIADO', 'INICIADO Y EN TRÁMITE', 'A PRESUPUESTAR')
  )
  AND NOT EXISTS (
    SELECT 1
    FROM DET_RECLAMOS_CLIENTES D2
    WHERE D2.COD_RECLAMO = D.COD_RECLAMO
      AND (
           D2.FECHA_ORDEN > D.FECHA_ORDEN
        OR (
             D2.FECHA_ORDEN = D.FECHA_ORDEN
         AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE
           )
          )
  );
