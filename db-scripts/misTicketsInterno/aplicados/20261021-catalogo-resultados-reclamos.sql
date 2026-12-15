-- Change: flc-reordenar-estados-acciones-tickets | Task: 2.3 | Server: manual | Aplicado: 2026-10-21
-- RESULTADOS_RECLAMOS: renombres, movimiento de FK COD_ESTADO_RECLAMO, ACTIVO=1/0, alta de fila
-- nueva. Requiere que 01-alta-columna-activo-resultados.sql ya se haya aplicado (columna ACTIVO).
-- Rollback (valores originales de las filas existentes; el INSERT revierte con el DELETE del
-- encabezado, ver db-scripts/README.md): rollback/20261021-catalogo-resultados-reclamos-rollback.sql
-- Verificado contra la base: la fila nueva quedó con COD_RESULTADO_RECLAMO=19 (generador).

-- Resultados activos (13): renombres + reactivación
UPDATE RESULTADOS_RECLAMOS SET DESCRIPCION = 'PARA PRESUPUESTAR', ACTIVO = 1
WHERE COD_RESULTADO_RECLAMO = 18 AND DESCRIPCION = 'A PRESUPUESTAR';

UPDATE RESULTADOS_RECLAMOS SET DESCRIPCION = 'ESPERANDO CONFIRMACIÓN DE CIERRE'
WHERE COD_RESULTADO_RECLAMO = 17 AND DESCRIPCION = 'PENDIENTE DE CONFIRMACIÓN DEL CLIENTE';

-- Resultados activos: mover FK COD_ESTADO_RECLAMO (mismo COD_RESULTADO_RECLAMO, cambia el estado padre)
UPDATE RESULTADOS_RECLAMOS SET COD_ESTADO_RECLAMO = 4
WHERE COD_RESULTADO_RECLAMO = 11 AND DESCRIPCION = 'PARA REVISAR' AND COD_ESTADO_RECLAMO = 2;

UPDATE RESULTADOS_RECLAMOS SET COD_ESTADO_RECLAMO = 8
WHERE COD_RESULTADO_RECLAMO = 15 AND DESCRIPCION = 'A FACTURAR' AND COD_ESTADO_RECLAMO = 3;

-- Confirmar ACTIVO=1 en el resto de los activos sin cambios de texto/FK (ya deberían ser el default,
-- se deja explícito por claridad y para cubrir el caso de que el DEFAULT no haya aplicado a filas
-- preexistentes al momento del ALTER)
UPDATE RESULTADOS_RECLAMOS SET ACTIVO = 1
WHERE COD_RESULTADO_RECLAMO IN (13, 12, 14, 8, 5, 16, 100, 7, 11, 15, 17, 18);

-- Alta del resultado nuevo (ESPERANDO SU RESPUESTA, cod 101)
INSERT INTO RESULTADOS_RECLAMOS
  (COD_ESTADO_RECLAMO, COD_SECTOR_DERIVADO, DESCRIPCION, CERRADO, ARCHIVADO, ACTIVO)
VALUES
  (101, 2, 'ESPERANDO INFORMACIÓN DEL CLIENTE', 0, 0, 1);
-- Rollback de este INSERT (ejecutar solo si se revierte este script completo):
-- DELETE FROM RESULTADOS_RECLAMOS WHERE DESCRIPCION = 'ESPERANDO INFORMACIÓN DEL CLIENTE' AND COD_ESTADO_RECLAMO = 101;

-- Resultados legacy: pasan a ACTIVO=0, sin tocar su FK (quedan históricos, invisibles vía ACTIVO=0)
UPDATE RESULTADOS_RECLAMOS SET ACTIVO = 0
WHERE COD_RESULTADO_RECLAMO IN (3, 10, 2, 4, 9, 6, 102);
