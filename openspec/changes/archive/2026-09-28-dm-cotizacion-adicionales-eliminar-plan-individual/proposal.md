## Why

En `abm/crm_cotizacion_adicionales`, al destildar un plan individual de la segunda persona (o
siguientes) del grupo, el plan no se elimina de la cotización. El formulario envía a
`crmEliminarPlanIndividual` → `PROC_DELETE_ADIC_IND` el `ORDEN` del integrante (posición de la
persona en el grupo), pero el SP filtra por `ORDEN_DET_CFG` (número de línea del plan dentro de esa
persona, que arranca en 1 para cada una). Para la persona 1 funciona de casualidad; para la persona 2
en adelante no borra nada, y si una persona tiene varios planes puede borrar el equivocado.

Además, `PROC_GET_TODOS_ADIC_IND` (webservice `crmPlanesIndividualesAsignados`) hace un
`SELECT ... INTO` singleton sobre `PROC_GET_ADIC_IND`, que es selectable y devuelve una fila por plan:
cuando una persona tiene más de un plan individual la consulta falla (reproducido con
`COD_CONFIGURACION = 651904`) y la pantalla no marca ningún plan asignado. Sin esa lista el formulario
tampoco puede saber qué línea de plan borrar.

## What Changes

- `PROC_GET_TODOS_ADIC_IND`: reemplazar el `SELECT ... INTO` singleton por un `FOR SELECT ... DO
  SUSPEND` anidado sobre `PROC_GET_ADIC_IND`, para devolver una fila por plan individual asignado
  (misma firma de entrada y mismas columnas de salida; `NOMBRE_PLAN` se amplía de `VARCHAR(50)` a
  `VARCHAR(80)` para alinearlo con `PROC_GET_ADIC_IND`, y `MONTO_SEGURO_VIDA` pasa de `NULL` fijo a
  su valor real).
- `FORM_SCRIPTS` de `abm/crm_cotizacion_adicionales`:
  - `listarPlanesIndividualesAsignados()` guarda el `ORDEN_PLAN` de cada plan asignado en su
    checkbox (`planIndiv-<COD_PLAN>-<COD_CLIENTE>-<ORDEN>`) y limpia el estado de los checkboxes que
    ya no están asignados.
  - `agregarPlanIndividual()`, al destildar, envía ese `ORDEN_PLAN` como `PORDEN` a
    `crmEliminarPlanIndividual` en lugar de `integrante.ORDEN`.
- `PROC_DELETE_ADIC_IND` **no se modifica**: su contrato (`PORDEN` = `ORDEN_DET_CFG`) es el que ya
  usan los demás formularios vía `ws_crm_quitar_plan_grupal_a_contrato`.

## Capabilities

### New Capabilities
- `crm_cotizacion_adicionales/planes-individuales-cotizacion`: asignación, visualización y
  eliminación de planes individuales por integrante en la cotización de adicionales.

### Modified Capabilities
_(ninguna — no hay spec previa de este formulario en `openspec/specs/`)_

## Impact

**Código / formulario afectado**
- `JK3-ADA/Forms/111741664-crm_cotizacion_adicionales/eventos/111741664-FORM_SCRIPTS.js`
  (funciones `agregarPlanIndividual`, `listarPlanesIndividualesAsignados`). Es un evento existente:
  se edita el `.js` directo y luego se compila.

**Tools MCP para el cambio estructural**
- Ninguna tool de estructura (sin controles ni columnas nuevas). Solo `compilar_y_previsualizar`
  después de editar el evento.

**Cambios de BD**
- Sin cambios de esquema (tablas). Se modifica el SP `PROC_GET_TODOS_ADIC_IND` (lógica interna,
  misma firma) mediante script en
  `db-scripts/crm_cotizacion_adicionales/pendientes/`, con confirmación del desarrollador antes de
  ejecutarlo.

**Consumidores de objetos existentes modificados** (`JKMT_DONDE_SE_USA`)
- `PROC_GET_TODOS_ADIC_IND` — cambio de lógica interna + ampliación de `NOMBRE_PLAN` a `VARCHAR(80)`
  (cambio de dominio de un campo de salida → riesgo **ALTO** por tabla, acotado en la práctica porque
  hay un único consumidor y la ampliación no trunca nada):
  - `abm/crm_cotizacion_adicionales` (`FORM_SCRIPTS`) vía `crmPlanesIndividualesAsignados`: es el
    formulario de este change; único consumidor encontrado. Antes devolvía como máximo 1 fila por
    persona (o fallaba); ahora puede devolver varias, lo que el JS ya maneja con `forEach`.
- `PROC_DELETE_ADIC_IND` — no se modifica. Consumidores relevados para confirmar que no conviene
  tocarlo: `crmEliminarPlanIndividual` (`abm/crm_cotizacion_adicionales`) y
  `ws_crm_quitar_plan_grupal_a_contrato` (`abm/crm_paso2`, `abm/modificarcontratos`, `abm/sf_paso2`,
  `abm/crm_declaracion_de_salud`); estos últimos ya envían `ORDEN_DET_CFG` en `PORDEN`.

**Dependencias nuevas a declarar en `dependencias.json`**
- Ninguna: `crmAgregarPlanIndividual`, `crmEliminarPlanIndividual` y
  `crmPlanesIndividualesAsignados` ya están linkeados.
