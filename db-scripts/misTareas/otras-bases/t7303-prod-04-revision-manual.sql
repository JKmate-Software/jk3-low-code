-- Tarea 7303 | Change: apc-tarea-7303-horarios-sin-tarea-al-detener
-- Base: PRODUCCION del sistema de tareas. Solo lectura.
-- Lista, para que el desarrollador decida uno por uno, los registros sin tarea que NO se eliminan
-- automaticamente: SIN_OTRA (pueden ser pausas reales sin motivo) y los de NOTA_FIN no estandar.
-- La accion sobre cada uno (eliminar o asignar a un descanso) se decide en la tarea #7303 y, si
-- hace falta, se escribe en un script nuevo t7303-prod-05-*.sql con su propio respaldo.

SELECT T.COD_HORARIOS_DESARROLLADORES, T.COD_DESARROLLADOR, D.NOMBRE DESARROLLADOR, T.CLASE, T.NOTA_ESTANDAR,
       T.HORARIO_INICIO, T.HORARIO_FIN,
       CAST(DATEDIFF(SECOND FROM T.HORARIO_INICIO TO COALESCE(T.HORARIO_FIN, CURRENT_TIMESTAMP)) / 3600.0 AS NUMERIC(12, 2)) HORAS,
       SUBSTRING(T.NOTA_FIN FROM 1 FOR 200) NOTA_FIN,
       -- horario con tarea del mismo desarrollador que termino justo antes (pista de que se estaba haciendo)
       (SELECT FIRST 1 H.COD_ASIGNACION_JK3 FROM HORARIOS_DESARROLLADORES H
        WHERE H.COD_DESARROLLADOR = T.COD_DESARROLLADOR AND H.COD_ASIGNACION_JK3 IS NOT NULL
          AND H.HORARIO_FIN <= DATEADD(2 SECOND TO T.HORARIO_INICIO)
        ORDER BY H.HORARIO_FIN DESC) TAREA_ANTERIOR
FROM TMP_7303_HORARIOS_SIN_TAREA T
LEFT JOIN DESARROLLADORES D ON D.COD_DESARROLLADOR = T.COD_DESARROLLADOR
WHERE T.ELIMINADO IS NULL
ORDER BY T.NOTA_ESTANDAR, T.CLASE, T.COD_DESARROLLADOR, T.HORARIO_INICIO;
