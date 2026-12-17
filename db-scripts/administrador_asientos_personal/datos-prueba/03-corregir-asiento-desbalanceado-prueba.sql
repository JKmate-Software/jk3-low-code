-- DATOS DE PRUEBA - NO EJECUTAR EN PRODUCCIÓN
-- Base destino: DESARROLLO | Change: openspec/changes/rg-ticket-75293-administrador-asientos-personal
-- Limpieza: la hace 99-limpieza-fixtures-asientos-personal.sql (borra el asiento y su detalle en cascada)
--
-- Task 5.6, alternativa C: simula la corrección del asiento desbalanceado de prueba (generado con el
-- modelo 900002, sin la línea de deducciones) agregando la línea que falta, para verificar que la
-- grilla del administrador pasa a "Balanceado". El ABM abm/asientos_modulos no permite guardar asientos
-- de Personal (no carga la liquidación). Reemplazar 1332108 por el asiento generado en la prueba.

INSERT INTO DET_ASIENTOS_MODULOS (COD_ASIENTO, ITEM, DEBE, HABER, COD_CUENTA, LEYENDA)
SELECT A.COD_ASIENTO, 3, 0,
       (SELECT SUM(D.DEBE) - SUM(D.HABER) FROM DET_ASIENTOS_MODULOS D WHERE D.COD_ASIENTO = A.COD_ASIENTO),
       1073741996, 'Total deducciones (corrección prueba 75293)'
FROM ASIENTOS_MODULOS A
WHERE A.COD_ASIENTO = 1332108
  AND NOT EXISTS (SELECT 1 FROM DET_ASIENTOS_MODULOS D WHERE D.COD_ASIENTO = A.COD_ASIENTO AND D.ITEM = 3);
