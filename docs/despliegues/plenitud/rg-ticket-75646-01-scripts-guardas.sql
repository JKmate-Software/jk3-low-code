-- Ticket 75646 / Tarea 7161 / Change rg-ticket-75646-condicion-compra-vacia
-- Nueva versión del evento SCRIPTS (COD_TIPO_EVENTO 1030) de abm/ordenescompra (1002011537) en Plenitud.
-- Parte de la versión vigente del cliente (COD_PROCESO_SISTEMA_EVENTO 45560) y cambia SOLO las 5 guardas
-- de cargarComprobanteProveedor(): || -> &&. No trae los cambios posteriores de DESARROLLO.
-- Correr solo si 00-verificacion-previa.sql dio todo lo esperado.
-- El trigger TR_PROCESOS_SISTEMAS_EVENTOS_BI asigna COD_PROCESO_SISTEMA_EVENTO y COD_MODIFICACION.
-- Si existe una versión más nueva que la 45560 no inserta nada (0 filas): en ese caso, no seguir y revisar.
-- Rollback: ver rg-ticket-75646-README.md.

INSERT INTO PROCESOS_SISTEMAS_EVENTOS (
  COD_PROCESO_SISTEMA, COD_TIPO_EVENTO, CODIGO_JAVASCRIPT, OBS_PROGRAMADOR,
  FECHA_HORA_MODIFICACION, COD_DESARROLLADOR_MODIFICA, NOMBRE_FUNCION
)
SELECT
  E.COD_PROCESO_SISTEMA,
  E.COD_TIPO_EVENTO,
  REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(E.CODIGO_JAVASCRIPT,
    'resultados[0].COD_TIPO_COMPROBANTE !== "" || resultados[0].COD_TIPO_COMPROBANTE !== null) {',
    'resultados[0].COD_TIPO_COMPROBANTE !== "" && resultados[0].COD_TIPO_COMPROBANTE !== null) { // 2026-12-09: guardas || -> && en esta funcion (ticket 75646)'),
    'resultados[0].NRO_COMPROBANTE !== "" || resultados[0].NRO_COMPROBANTE !== null',
    'resultados[0].NRO_COMPROBANTE !== "" && resultados[0].NRO_COMPROBANTE !== null'),
    'resultados[0].COD_CONDICION_COMPRA !== "" || resultados[0].COD_CONDICION_COMPRA !== null',
    'resultados[0].COD_CONDICION_COMPRA !== "" && resultados[0].COD_CONDICION_COMPRA !== null'),
    'resultados[0].COD_SUCURSAL !== "" || resultados[0].COD_SUCURSAL !== null',
    'resultados[0].COD_SUCURSAL !== "" && resultados[0].COD_SUCURSAL !== null'),
    'resultados[0].COD_CENTRO_COSTO !== "" || resultados[0].COD_CENTRO_COSTO !== null',
    'resultados[0].COD_CENTRO_COSTO !== "" && resultados[0].COD_CENTRO_COSTO !== null'),
  'Ticket 75646: guardas || -> && en cargarComprobanteProveedor (despliegue manual)',
  CURRENT_TIMESTAMP,
  -1,
  E.NOMBRE_FUNCION
FROM PROCESOS_SISTEMAS_EVENTOS E
WHERE E.COD_PROCESO_SISTEMA_EVENTO = 45560
  AND NOT EXISTS (
    SELECT 1 FROM PROCESOS_SISTEMAS_EVENTOS N
    WHERE N.COD_PROCESO_SISTEMA = E.COD_PROCESO_SISTEMA
      AND N.COD_TIPO_EVENTO = E.COD_TIPO_EVENTO
      AND N.FECHA_HORA_MODIFICACION > E.FECHA_HORA_MODIFICACION
  );

COMMIT;

-- Verificación posterior. Esperado: la fila nueva arriba, LARGO = 175154 + 63 = 175217, CON_AND = 5,
-- CON_OR = 0 y TICKET > 0.
SELECT FIRST 2 E.COD_PROCESO_SISTEMA_EVENTO, E.COD_MODIFICACION, E.FECHA_HORA_MODIFICACION,
  CHAR_LENGTH(E.CODIGO_JAVASCRIPT) AS LARGO,
  (CHAR_LENGTH(E.CODIGO_JAVASCRIPT) - CHAR_LENGTH(REPLACE(E.CODIGO_JAVASCRIPT, '!== "" && resultados[0].', ''))) / 24 AS CON_AND,
  POSITION('resultados[0].COD_CONDICION_COMPRA !== "" || resultados[0].COD_CONDICION_COMPRA !== null' IN E.CODIGO_JAVASCRIPT) AS CON_OR,
  POSITION('ticket 75646' IN E.CODIGO_JAVASCRIPT) AS TICKET
FROM PROCESOS_SISTEMAS_EVENTOS E
WHERE E.COD_PROCESO_SISTEMA = 1002011537 AND E.COD_TIPO_EVENTO = 1030
ORDER BY E.FECHA_HORA_MODIFICACION DESC;
