## 1. Base de datos

- [x] 1.1 Respaldar el DDL vigente de `PROC_ADD_CREMACION_ROVIEDO` en
  `db-scripts/crm_cotizacion_productos/rollback/proc-add-cremacion-roviedo-plan-titular-rollback.sql`
  (con `extract_ddl` de `jk3-DESARROLLO`) y verificar que coincide con el cuerpo actual (llamada con `NULL`).
- [x] 1.2 Aplicar `db-scripts/crm_cotizacion_productos/pendientes/proc-add-cremacion-roviedo-plan-titular.sql`
  (`CREATE OR ALTER PROCEDURE PROC_ADD_CREMACION_ROVIEDO`) en DESARROLLO y verificar con `extract_ddl` que el SP
  declara `COD_PLAN_TITULAR`, lo carga desde `PROC_GET_DATOS_TIT` y lo pasa como segundo argumento a
  `PROC_GET_ADIC_IND_DISP`.

## 2. Verificación funcional

- [x] 2.1 Elegir una cotización de prueba con titular cuyo plan tenga filas en `PLAN_SERV_SOC_PLAN_ADIC` y comparar
  `SELECT COD_PLAN FROM PROC_GET_ADIC_IND_DISP(<cod>, NULL, CURRENT_DATE)` contra
  `SELECT COD_PLAN FROM PROC_GET_ADIC_IND_DISP(<cod>, (SELECT COD_PLAN_SERVICIO FROM PROC_GET_DATOS_TIT(<cod>)), CURRENT_DATE)`:
  la segunda lista no incluye los `COD_PLAN_SERVICIO_SOC_ADIC` del plan del titular (verificación con `SELECT`, sin
  ejecutar el SP que inserta).
  Nota: DESARROLLO no tiene planes con adicionales incluidos (`PLAN_SERV_SOC_PLAN_ADIC` con
  `COD_PLAN_SERVICIO_SOCIAL` NULL); verificado por el desarrollador en la base del cliente (2026-11-18).
- [x] 2.2 Verificar con `PROC_GET_DATOS_TIT` sobre una cotización sin titular que devuelve `COD_PLAN_SERVICIO` NULL,
  así que `PROC_ADD_CREMACION_ROVIEDO` mantiene el comportamiento actual.

## 3. Testing automatizado (Playwright)

- [x] 3.1 ~~El cambio es solo de SP y no altera la estructura del formulario: no hay spec nuevo. Si
  `crm_cotizacion_productos` está en `playwright/formularios.json`, correr `npm test -- -g "crm_cotizacion_productos"`
  como smoke; si no está, dejarlo indicado.~~
  ANULADA por el desarrollador (2026-11-18): el smoke falla por un error previo del formulario, ajeno a este change
  (`No se encontró el contenedor: divShowStep` al cargar).

## 4. Verificación manual

- [x] 4.1 En `abm/crm_cotizacion_productos`, ejecutar el flujo que llama al webservice `PROC_ADD_CREMACION_ROVIEDO`
  sobre una cotización de prueba con titular y confirmar (captura o descripción) que no se agregan adicionales que el
  plan del titular ya incluye. Requiere confirmación del desarrollador.
  Confirmado por el desarrollador: funcionó en la base del cliente (2026-11-18).
