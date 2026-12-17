-- Generador: estados de deuda de cuotas periodicas de HONDURAS (politica propia del cliente).
-- Ejemplo de generador de un cliente con su propio SP por solicitud.
-- Adaptado de generar_script_cuotas_per.sql (el que corre hoy en Honduras), sin OUTPUT:
-- el archivo de salida lo decide actualizar-estados-deuda.bat. Contrato en README.md.
-- Replica el filtro de PROC_ACT_EST_DEU_CREDITO: si ese SP cambia su WHERE, actualizar este archivo.
-- Requiere PROC_ACT_EST_DEU_CUOPER_X_CODCF en la base.

SET HEADING OFF;
SET COUNT OFF;
SET LIST OFF;

SELECT 'EXECUTE PROCEDURE PROC_ACT_EST_DEU_CUOPER_X_CODCF(' || CR.COD_CONFIGURACION || '); COMMIT;'
FROM CONFIG_CUOTAS_PERIODICAS CR
INNER JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = CR.COD_ESTADO_DEUDA
WHERE E.ACTIVA = 1
  AND COALESCE(E.PERMITE_CAMBIO_ESTADO, 1) = 1
ORDER BY CR.COD_CONFIGURACION;
