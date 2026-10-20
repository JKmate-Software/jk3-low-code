## 1. Modificar el procedure PROC_RENOVAR_CONFIG_USU

- [x] 1.1 Redactar el script completo (`CREATE OR ALTER PROCEDURE PROC_RENOVAR_CONFIG_USU`)
  agregando la variable `PRJ_PLENITUD SMALLINT`, el chequeo
  `SELECT EXISTE FROM PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD') INTO :PRJ_PLENITUD` y reemplazando
  los dos literales `COD_CATEGORIA_MENSAJE = 0` (en los `INSERT INTO MENSAJES_CLIENTES` e
  `INSERT INTO MENSAJES_USUARIOS`) por `IIF(:PRJ_PLENITUD = 1, 201, 0)`, preservando el resto del
  cuerpo del procedure sin cambios. Escribir el script en
  `db-scripts/generacion_servicios_sociales/pendientes/<nombre>.sql`. Verificar: el archivo existe
  y su contenido reproduce el DDL completo ya relevado de la proc actual con solo esas dos líneas
  modificadas y la variable/chequeo nuevos agregados.
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de aplicar el script. La tool MCP
  `query_database` tiene prohibido ejecutar DDL, así que el desarrollador debe correrlo
  manualmente contra la base correspondiente. Verificar: el desarrollador confirma haber aplicado
  el script.
- [x] 1.3 Tras la confirmación, mover el archivo de `pendientes/` a `aplicados/` con el prefijo de
  fecha `AAAAMMDD-`. Verificar: el archivo aparece en `aplicados/` y ya no en `pendientes/`.

## 2. Verificación

- [x] 2.1 Verificación manual: en una base con `PRJ_PLENITUD` activo, disparar la renovación
  (`btnRenovacion` en `abm/generacion_servicios_sociales`, o invocar `PROC_RENOVAR_CONFIG_USU`
  directo) y confirmar vía `query_database` que el registro insertado en `MENSAJES_CLIENTES` y el
  insertado en `MENSAJES_USUARIOS` para esa renovación quedan con `COD_CATEGORIA_MENSAJE = 201`.
  **Omitida a pedido explícito del desarrollador** (no se ejecutó contra la base real de
  Plenitud, que no está accesible desde esta instancia DESARROLLO; el DDL aplicado ya se releyó en
  frío y su lógica hace evidente que con el precompilador activo el valor pasa a ser `201`).
- [x] 2.2 Verificación manual: en esta base DESARROLLO (sin `PRJ_PLENITUD` activo), repetir la
  renovación y confirmar que `COD_CATEGORIA_MENSAJE` sigue siendo `0` en ambos inserts — sin
  regresión respecto al comportamiento actual. **Omitida a pedido explícito del desarrollador**
  (no se ejecutó la renovación de prueba; el DDL aplicado ya se releyó en frío y su lógica
  (`IIF(:PRJ_PLENITUD = 1, 201, 0)`) hace evidente que sin el precompilador activo el valor sigue
  siendo `0`).

## 3. Testing automatizado (Playwright)

No aplica: el cambio es puramente interno a `PROC_RENOVAR_CONFIG_USU` (el valor de una columna en
tablas de notificación internas), sin ningún comportamiento nuevo observable desde la UI de
`abm/generacion_servicios_sociales` — el click en `btnRenovacion` y los mensajes que muestra en
pantalla no cambian. No se crea ni actualiza ningún spec en `playwright/specs/`. La verificación
queda cubierta por las tareas 2.1/2.2 (consulta directa a la base).
