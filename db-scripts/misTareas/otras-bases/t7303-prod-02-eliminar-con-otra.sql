-- Tarea 7303 | Change: apc-tarea-7303-horarios-sin-tarea-al-detener
-- Base: PRODUCCION del sistema de tareas. A mano, una sentencia por vez, despues de t7303-prod-01-respaldo.sql
-- y con el listado de ese script revisado (cantidades re-medidas en produccion).
-- Elimina SOLO los registros sin tarea que empezaron con otra tarea en curso (CLASE = 'CON_OTRA') y
-- con NOTA_FIN vacia o automatica (NOTA_ESTANDAR = 1). No son tiempo real: la otra tarea ya cuenta esas horas.
-- Los SIN_OTRA y los de NOTA_FIN no estandar quedan para revision manual (t7303-prod-04-revision-manual.sql).
-- Inverso: t7303-prod-03-rollback.sql.

-- 1. Marca en el respaldo lo que se va a eliminar (solo filas que siguen existiendo y siguen sin tarea)
UPDATE TMP_7303_HORARIOS_SIN_TAREA T SET T.ELIMINADO = CURRENT_TIMESTAMP
WHERE T.CLASE = 'CON_OTRA' AND T.NOTA_ESTANDAR = 1 AND T.ELIMINADO IS NULL
  AND EXISTS (SELECT 1 FROM HORARIOS_DESARROLLADORES H
              WHERE H.COD_HORARIOS_DESARROLLADORES = T.COD_HORARIOS_DESARROLLADORES
                AND H.COD_ASIGNACION_JK3 IS NULL);

-- 2. Elimina exactamente las filas marcadas
DELETE FROM HORARIOS_DESARROLLADORES H
WHERE H.COD_ASIGNACION_JK3 IS NULL
  AND EXISTS (SELECT 1 FROM TMP_7303_HORARIOS_SIN_TAREA T
              WHERE T.COD_HORARIOS_DESARROLLADORES = H.COD_HORARIOS_DESARROLLADORES
                AND T.ELIMINADO IS NOT NULL);

-- 3. Control antes de confirmar: MARCADOS = cantidad que informo el DELETE, y RESTAN_SIN_TAREA =
--    SIN_OTRA + no estandar del listado. Si no coincide: ROLLBACK; y revisar.
SELECT (SELECT COUNT(*) FROM TMP_7303_HORARIOS_SIN_TAREA WHERE ELIMINADO IS NOT NULL) MARCADOS,
       (SELECT COUNT(*) FROM HORARIOS_DESARROLLADORES WHERE COD_ASIGNACION_JK3 IS NULL) RESTAN_SIN_TAREA
FROM RDB$DATABASE;

COMMIT;
