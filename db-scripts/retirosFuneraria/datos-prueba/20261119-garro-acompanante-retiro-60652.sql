-- Datos de prueba (descartables) -- change fl-retiros-funeraria-filtro-acompanante, task 1.4 / 2.2
-- A pedido del desarrollador (2026-11-19): en el retiro de hoy (COD_SERVICIO_SEPELIO 60652), el empleado
-- GARRO RIVERA SANDRA YULIETH (COD_EMPLEADO 2604) pasa de CONDUCTOR (funcion 2) a ACOMPAÑANTE (funcion 3).
-- Estado previo: COD_SERVICIO_SEPELIO_OPERADOR 49, COD_FUNCION_OPERACION_SERV_SEP = 2.
-- REVERTIDO el 2026-11-19 tras la verificacion de 1.4 / 2.2 (la fila 49 volvio a funcion 2).

UPDATE SERVICIOS_SEPELIOS_OPERADORES
SET COD_FUNCION_OPERACION_SERV_SEP = 3
WHERE COD_SERVICIO_SEPELIO_OPERADOR = 49;

-- Revertir:
-- UPDATE SERVICIOS_SEPELIOS_OPERADORES SET COD_FUNCION_OPERACION_SERV_SEP = 2 WHERE COD_SERVICIO_SEPELIO_OPERADOR = 49;
