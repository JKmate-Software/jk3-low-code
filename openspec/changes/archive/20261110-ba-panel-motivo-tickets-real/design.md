## Context

`HTMLBOX_PANEL_MOTIVO_TICKETS` (`COD_PROCESO_SISTEMA_CONTROL` 170772655) del formulario
`abm/dashboardDocumentacionProcesos` tiene hoy una barra de 4 segmentos y su leyenda quemadas en el
HTML del control (`TEXTO`), sin ningún evento ni webservice detrás. No hay precedente de selector de
período con datos reales dentro de un panel de este dashboard -- el precedente de maquetado a
reutilizar es `SELECTOR_VISTAS_DASHD` (grupo de botones `.selector-mostrar-grupo`/
`.selector-mostrar-btn`, ya usado para alternar entre las vistas "Prioridad por tickets"/"Consultar
documentación" de este mismo formulario, con su CSS ya inyectado en `170771186-FORM_onLoad.js`),
**no** los `<select class="form-control">` nativos (`SELECT_ORDEN_PRIORIDAD_DASHD`/
`SELECT_FILTRO_DOC_PROC`) que filtran las grillas de esas vistas -- corrección hecha durante la
implementación, a pedido explícito del desarrollador (ver proposal.md - Why).

## Goals / Non-Goals

**Goals:**
- Resolver, del lado SQL, la distribución de `RECLAMOS` por `COD_TIPO_TICKET` para los tres períodos
  pedidos en un único SP, dejando la agregación y el cálculo de porcentajes en la base (no en JS).
- Mantener el patrón ya usado en el dashboard para selectores embebidos en el `TEXTO` de un panel
  (mismo maquetado/clases), sin introducir un componente nuevo.

**Non-Goals:**
- No se toca el selector de rango de fechas del header general del dashboard (si existiera) -- queda
  fuera, como ya aclara el proposal.

## Decisions

- **Nombre del SP:** `PROC_GET_MOTIVO_TICKETS_DASHD` (29 caracteres, dentro del límite de 31 de
  Firebird 3) -- prefijo `PROC_GET_` porque es una consulta simple (sin alta/baja), siguiendo
  `firebird-conventions`. Es invocado directamente por el webservice (app externa), así que lleva el
  contrato `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)` y un `SELECTABLE` con las columnas
  `COD_TIPO_TICKET`, `DESCRIPCION_TIPO_TICKET`, `CANTIDAD`, `PORCENTAJE`.
- **Parámetro de período:** un único `P_PERIODO VARCHAR(10)` con los valores `'SEMANA'`, `'MES'`,
  `'TODOS'` (en vez de 3 SPs o de mandar fechas calculadas desde JS), para que el cálculo de "lunes
  de esta semana" / "día 1 de este mes" sea responsabilidad del SP y no se duplique en JS ni quede
  sujeto a desfasajes de huso horario del navegador del cliente.
- **Agrupación y filtro de fecha:** se agrupa directamente por `RECLAMOS.COD_TIPO_TICKET` (columna
  `SMALLINT DEFAULT 9`, siempre con valor -- no hace falta filtrar ni excluir por
  `COD_PROCESO_SISTEMA`, confirmado con el desarrollador) y se filtra por `RECLAMOS.FECHA_HORA`
  (fecha de **creación** del ticket), nunca por `FECHA_HORA_AUDITO` (que es la fecha de la última
  auditoría/actualización, columna separada y nullable en la tabla).
- **Cálculo de porcentaje en el SP:** el SP devuelve `CANTIDAD` y `PORCENTAJE` ya calculados
  (`ROUND(CANTIDAD * 100.0 / total, 0)` o equivalente) para que el JS del panel solo pinte lo que
  recibe, sin reimplementar la agregación ni arriesgar descuadres de redondeo entre filas.
- **Alta del webservice:** vía `crear_webservice_desde_procedure` (tool MCP), que genera el
  `DATASET_PROCEDURE` y lo linkea al formulario en la misma llamada -- camino oficial, idempotente,
  evita el alta manual histórica.
- **Render del panel:** plantilla HTML con marcadores `[MARCADOR]` + `.html()` vía jQuery (convención
  del repo para HTML dinámico embebido, mismo patrón que `STAT_*_VALOR` en
  `HTMLBOX_STATS_PRIORIDAD_TICKETS`). El SP devuelve **siempre una fila por cada `TIPOS_TICKET` con
  `ACTIVO = 1`** (6 al momento de este change), con `CANTIDAD`/`PORCENTAJE` en 0 para los tipos sin
  tickets en el período -- corrección hecha durante la implementación: la primera versión solo
  devolvía los tipos con datos ("tantos segmentos como datos haya"), pero el desarrollador pidió
  mostrar siempre el catálogo completo. Si el período no tiene ningún ticket (total = 0, todos los
  `CANTIDAD` en 0), la barra se repinta como un único segmento gris (`#ADB5BD`) al 100% de ancho --
  placeholder de "sin datos en este período" -- mientras la leyenda sigue listando los 6 tipos en 0%.
- **Selector de período -- maquetado:** grupo de botones `.selector-mostrar-grupo`/
  `.selector-mostrar-btn` (mismo maquetado/clases y CSS ya inyectado que `SELECTOR_VISTAS_DASHD`),
  embebido directo en el `TEXTO` del `HTMLBOX` (no es un control `SELECT` nativo). El `click` del
  botón activo se bindea en `170771186-FORM_onLoad.js` con el mismo patrón ya usado para
  `#selector-vistas-dashd button` (toggle de clase `active` + callback), no un evento `change` de
  `<select>`; el handler invoca `WebserviceJKMT.Ejecutar` con el período del botón clickeado y vuelve
  a pintar el panel. Se registra junto con la carga inicial (período por defecto `'SEMANA'`) en
  `170771186-FORM_onLoad.js`.

## Risks / Trade-offs

- [Riesgo] El `TIPO` de parámetro de webservice para `P_PERIODO` (`VarChar`) y para las columnas de
  salida (`Integer`/`Decimal` para `PORCENTAJE`) no tiene mapeo 100% confirmado contra
  `PROC_AUTOGENERAR_WS_FROM_PROC` (ver `jk3-javascript-conventions`, sección de tipos). Mitigación:
  verificar el resultado real de `crear_webservice_desde_procedure` contra
  `consultar_parametros_webservice` antes de dar la tarea de alta por cerrada.
