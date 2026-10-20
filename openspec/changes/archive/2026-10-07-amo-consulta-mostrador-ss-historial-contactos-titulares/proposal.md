**Tarea JKmate:** #6239 -- Consulta Mostrador SS: historial de contactos de todos los titulares de la solicitud
**Ticket JKmate:** #74289 -- Ajuste en Consulta de Mostrador

## Why

En `abm/ConsultaMostradorServiciosSociales`, la solapa Contactos (`TAB_CONTACTOS`) solo muestra los
`MENSAJES_CLIENTES` del titular actual de la solicitud (`txtcodclie`). Cuando se cambia el titular,
los contactos cargados con titulares anteriores dejan de verse y se pierde la trazabilidad de la
atención sobre esa solicitud.

## What Changes

- La solapa `TAB_CONTACTOS` pasa a tener dos sub-solapas:
  - **"Titular actual"**: lo que existe hoy, sin cambios de comportamiento (grilla `grillamensajes`,
    colores por categoría, carga de mensajes con `ddlCatMensaje`/`txtMensaje`/botón Cargar).
  - **"Historial de titulares"** (nueva, solo lectura): los `MENSAJES_CLIENTES` de los titulares
    **anteriores** de la solicitud (`TXTCOD_CONFIG`) — quienes figuran como titulares en el historial
    pero hoy no lo son —, ordenados por fecha descendente, con una columna que indica el titular. Los
    del titular actual ya se ven en "Titular actual" y no se repiten acá.
- SP nuevo `PROC_GET_MENSAJES_SOLICITUD_EXT(P_COD_CONFIGURACION)` que resuelve los titulares
  anteriores de la solicitud y devuelve sus mensajes.
- Webservices nuevos `PROC_GET_MENSAJES_SOLICITUD_EXT` y `FIRST100_PROC_GET_MENSAJES_SOLICITUD_EXT`
  (este último limita a 100 filas para instalaciones con precompilador `PRJ_ODONTOS`).
- Índice nuevo `IDX_HIST_CFG_CUO_PER_CLI_CONFIG` sobre `HIST_CONFIG_CUOTA_PER_CLI (COD_CONFIGURACION)`
  para que la búsqueda de titulares por solicitud no recorra la tabla completa.
- No hay cambios **BREAKING**: `PROC_GET_MENSAJES_CLIENTES_EXT` y `PROC_GRABAR_MENSAJE_EVENTO`
  (compartidos con otros formularios) no se tocan.

## Capabilities

### New Capabilities
- `consulta_mostrador_servicios_sociales/historial-contactos-titulares`: vista de solo lectura, dentro
  de la solapa Contactos, de los contactos de los titulares anteriores de la solicitud, junto con la
  preservación del comportamiento actual en la sub-solapa "Titular actual".

### Modified Capabilities
_(ninguna — las specs existentes de este formulario no cubren la solapa Contactos)_

## Impact

**Código / formulario afectado**
- `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/` (`abm/ConsultaMostradorServiciosSociales`).
- `eventos/1000010134-FORM_SCRIPTS.js`: función de carga nueva para la grilla de historial, handler de
  click de la sub-solapa nueva, y `pintarFilas()` parametrizada por id de grilla (por defecto sigue
  pintando `grillamensajes`, así que las llamadas actuales no cambian). El handler existente
  `$("#TAB_TAB_CONTACTOS").click(...)` se mantiene.

**Tools MCP (cambio estructural)**
- `crear_control`: un `TABCONTAINER` dentro de `TAB_CONTACTOS`, dos `TABPANEL` hijos y un `SELGRID`
  de solo lectura en el segundo `TABPANEL`.
- `mover_control`: `grillamensajes`, `CONTROL_FORM_10079298` (HTMLBOX), `ddlCatMensaje`, `txtMensaje`
  y `CONTROL_FORM_100801125` (Cargar) al primer `TABPANEL`.
- `agregar_columna_grilla` para las columnas de la grilla nueva.
- `crear_webservice_desde_procedure` / `linkear_webservice_formulario` para los webservices nuevos.
- `compilar_y_previsualizar` al cierre de cada tanda.

**Base de datos** (scripts en `db-scripts/ConsultaMostradorServiciosSociales/pendientes/`, se aplican
solo con confirmación explícita del desarrollador)
- `CREATE INDEX IDX_HIST_CFG_CUO_PER_CLI_CONFIG ON HIST_CONFIG_CUOTA_PER_CLI (COD_CONFIGURACION)`.
- `CREATE PROCEDURE PROC_GET_MENSAJES_SOLICITUD_EXT` (nuevo).
- Sin cambios de esquema en tablas existentes; no se modifica ningún SP existente ajeno a este change.
- Revisión 2026-10-06 (solo titulares anteriores): `CREATE OR ALTER` de `PROC_GET_MENSAJES_SOLICITUD_EXT`
  con la misma firma y las mismas columnas de salida; solo cambia la lógica interna (riesgo **MEDIO**).
  `JKMT_DONDE_SE_USA` confirma que sus únicos consumidores son `PROC_GET_MENSAJES_SOLICITUD_EXT` y
  `FIRST100_PROC_GET_MENSAJES_SOLICITUD_EXT`, ambos usados solo desde `FORM_SCRIPTS` de este formulario.
  No requiere cambios de JS ni de webservices. Se aplica en cada base donde ya esté el SP (DESARROLLO,
  Plenitud).

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**
- Webservice `PROC_GET_MENSAJES_SOLICITUD_EXT`.
- Webservice `FIRST100_PROC_GET_MENSAJES_SOLICITUD_EXT`.

**Objetos compartidos que NO se modifican** (fuera de alcance por la cantidad de consumidores):
`PROC_GET_MENSAJES_CLIENTES_EXT` (unos 10 formularios) y `PROC_GRABAR_MENSAJE_EVENTO` (unos 15
formularios). Como este change solo crea objetos nuevos, no hace falta medir el impacto con
`JKMT_DONDE_SE_USA`.
