**Tarea JKmate:** #6044 -- Agregar tab "Servicios Utilizados" en abm/consultageneralcliente (réplica del TabSheet4 del Delphi)

## Why

El formulario Delphi `UFormConsultaGralCliente` tiene un tab "Servicios Utilizados" (TabSheet4) que muestra, para un cliente, el saldo de servicios disponibles y el detalle de los ya consumidos. Ese tab no existe en la versión web `abm/consultageneralcliente`, por lo que el operador debe abrir el Delphi para consultar esa información.

## What Changes

- Se agrega un tab nuevo "Servicios Utilizados" en `abm/consultageneralcliente` con dos grillas: servicios disponibles (saldo por artículo) y servicios utilizados (detalle de bajas, por cliente y opcionalmente por propuesta).
- Se crean dos stored procedures nuevos y dedicados (`PROC_GET_SERV_ADQ_DISP_X_CLI`, `PROC_GET_SERV_UTIL_X_CLI_PROP`) que leen `HIST_ARTICULOS_ADQUIRIDOS`. No se modifican los SP compartidos existentes (`PROC_SERV_ADQUIRIDOS`, `PROC_SERV_ADQUIRIDOS_UTIL`).
- Se crean dos webservices nuevos, con el mismo nombre que el SP que exponen (convención `jk3-javascript-conventions`: webservice sin prefijo, igual al SP): `PROC_GET_SERV_ADQ_DISP_X_CLI` y `PROC_GET_SERV_UTIL_X_CLI_PROP`, y se linkean al formulario.
- Desvío deliberado respecto del Delphi: la grilla de "disponibles" no reproduce la rama de propuesta (el campo `COD_PROPUESTA` está 100% NULL en la base real) y la columna "Reservado a" usa `COALESCE(OBSERVACION, '')` para no quedar vacía cuando falta la observación (29% de los casos en el Delphi original).

## Capabilities

### New Capabilities
- `consultageneralcliente/servicios-utilizados-cliente`: consulta del saldo de servicios disponibles y el detalle de servicios utilizados por un cliente (y opcionalmente por propuesta), vía el tab nuevo y los dos stored procedures/webservices dedicados.

### Modified Capabilities

(ninguna — no cambia el comportamiento de ninguna capability existente; `PROC_SERV_ADQUIRIDOS`/`PROC_SERV_ADQUIRIDOS_UTIL` y sus 3 consumidores actuales no se tocan)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011519-consultageneralcliente` (`abm/consultageneralcliente`, COD_PROCESO_SISTEMA 1002011519). Edición directa del evento ya existente `eventos/1002011519-FORM_SCRIPTS.js` (agregar `cargarServiciosDisponibles`, `cargarServiciosUtilizados`, registrarlas en `limpiarGrillas()` e invocarlas desde `MostrarTablas()`).
- **Tools MCP para el cambio estructural**: `crear_control` (tab hijo de `CONTROL_FORM_10020259`, dos grillas), `agregar_columna_grilla` (columnas de ambas grillas), `crear_webservice_desde_procedure` (los dos webservices nuevos), `linkear_webservice_formulario`. Cierre con `compilar_y_previsualizar`.
- **Cambios de BD**: sí — dos stored procedures nuevos (`PROC_GET_SERV_ADQ_DISP_X_CLI`, `PROC_GET_SERV_UTIL_X_CLI_PROP`), sin tocar objetos existentes. Script a escribir en `db-scripts/consultageneralcliente/pendientes/` (ver tasks.md), pendiente de confirmación explícita del desarrollador antes de ejecutarse.
- **Dependencias nuevas a declarar en dependencias.json**: `PROC_GET_SERV_ADQ_DISP_X_CLI` y `PROC_GET_SERV_UTIL_X_CLI_PROP` en `dependencias/dependencias.json` del formulario (hoy vacío en `webservices`).
