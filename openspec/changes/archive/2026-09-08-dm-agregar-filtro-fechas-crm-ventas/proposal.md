## Why

El formulario `abm/crm_ventas` (`111741613-crm_ventas`) ya permite filtrar la grilla de contratos
del vendedor por texto (`BUSCARVENTA`) y por estado (`ESTADOVENTA`), pero no por un rango de
fechas. Un vendedor o jefe de equipo que necesita revisar solo lo emitido en un período puntual
(por ejemplo, un mes cerrado, o un rango a pedido de administración) hoy tiene que revisar toda la
lista sin poder acotarla por fecha.

## What Changes

- Se agregan dos controles de fecha (`FECHA_DESDE`, `FECHA_HASTA`) al formulario `abm/crm_ventas`,
  junto a los filtros existentes (`BUSCARVENTA`, `ESTADOVENTA`).
- Se agregan dos parámetros de entrada nuevos, `FECHA_DESDE` y `FECHA_HASTA` (nullable, sin filtrar
  si vienen vacíos), al procedure/webservice existente `PROC_GET_CONTRATOS_VENDEDOR_CRM`, para
  acotar el resultado por `FECHA_EMISION` (fecha de emisión/venta del contrato) — confirmado con el
  desarrollador; no aplica sobre `PROXIMO_VENCIMIENTO`.
- Se actualiza `cargarVentas()` (evento `FORM_SCRIPTS`) para leer esos dos controles y pasarlos en
  la llamada a `WebserviceJKMT.Ejecutar("PROC_GET_CONTRATOS_VENDEDOR_CRM", ...)`, y para disparar
  la recarga de la grilla cuando cambian.

## Capabilities

### New Capabilities
- `crm_ventas/filtro-fechas-contratos-vendedor`: comportamiento del filtro de rango de fechas
  (desde/hasta) sobre la grilla de contratos del vendedor en `abm/crm_ventas`.

### Modified Capabilities
(ninguna — no existe spec previa que documente el filtrado de esta grilla; `crm_ventas/resumen-
ventas-vendedor`, la única capability archivada de este formulario, cubre el panel de resumen
estático, no la grilla de contratos ni sus filtros)

## Impact

- **Código/formulario afectado**: `abm/crm_ventas` (`111741613-crm_ventas`) — 2 controles nuevos
  (tipo fecha) y el evento `FORM_SCRIPTS` (función `cargarVentas()`), más el evento que dispare la
  recarga al cambiar cada fecha (a definir en design.md/tasks.md: `crear_evento_control` con
  `ONCHANGE` o equivalente).
- **Tools MCP para el cambio**: `crear_control` (2 controles de fecha), `crear_evento_control`
  (disparo de recarga), edición directa del `.js` existente de `eventos/111741613-FORM_SCRIPTS.js`
  (evento ya existente, se puede editar el archivo directo), seguido de
  `compilar_y_previsualizar`.
- **Cambios de BD**: modificación del procedure existente `PROC_GET_CONTRATOS_VENDEDOR_CRM`
  (agrega 2 parámetros de entrada `FECHA_DESDE DATE`, `FECHA_HASTA DATE`, ambos nullable) — el
  script se escribe en `db-scripts/crm_ventas/pendientes/` y requiere confirmación explícita del
  desarrollador antes de aplicarse (ver `db-scripts/README.md`). El webservice
  `PROC_GET_CONTRATOS_VENDEDOR_CRM` (tipo `DATASET_SQL`) también necesita actualizarse para
  declarar los 2 parámetros nuevos (`agregar_parametro_webservice`).
- **Riesgo de modificar un objeto existente** (`JKMT_DONDE_SE_USA('PROC_GET_CONTRATOS_VENDEDOR_CRM', NULL, NULL, NULL)`):
  el procedure/webservice solo lo consume el propio formulario `abm/crm_ventas` (evento
  `FORM_SCRIPTS`) — ningún otro formulario, browser ni reporte aparece como consumidor. Clasificación
  según la tabla de riesgo: **agregar parámetro de entrada = ALTO**, pero con alcance de impacto
  acotado a este único formulario (no hay otros consumidores a los que se les rompa la firma).
- **Dependencias nuevas**: ninguna — el webservice ya está linkeado en
  `dependencias/dependencias.json`; solo cambia su firma de parámetros, no se linkea un objeto
  nuevo.
