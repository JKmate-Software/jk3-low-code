## Context

Ver `proposal.md` (Why). Estado actual relevante:

- `CONFIG_CLIENTE_SERV_ADIC_TEMP` (PK `COD_CLIENTE, COD_CONFIGURACION, ORDEN_DET_CFG, ORDEN`):
  `ORDEN` = posición del integrante en el grupo; `ORDEN_DET_CFG` = línea de plan dentro de ese
  `COD_CLIENTE`, asignada por `PROC_INSERT_ADIC` como `MAX(ORDEN_DET_CFG)+1` por cliente.
- `PROC_DELETE_ADIC_IND(PCOD_CONFIGURACION, PCOD_CLIENTE, PORDEN)` borra por `ORDEN_DET_CFG = PORDEN`
  y después renumera `ORDEN_DET_CFG` del cliente (1..n). Contrato ya consumido correctamente por
  `ws_crm_quitar_plan_grupal_a_contrato` en otros 4 formularios.
- `PROC_GET_TODOS_ADIC_IND(COD_CONFIGURACION)` recorre `CONFIG_CUOTA_PER_CLI_TEMP` y, por
  integrante, hace `SELECT ... FROM PROC_GET_ADIC_IND(...) INTO ...` (singleton). `PROC_GET_ADIC_IND`
  es selectable y devuelve una fila por plan (ya expone `ORDEN_PLAN`).
- `FORM_SCRIPTS` (`111741664-FORM_SCRIPTS.js`): `obtenerPlanesIndividuales()` arma los checkboxes
  `planIndiv-<COD_PLAN>-<COD_CLIENTE>-<ORDEN>` con
  `onclick='agregarPlanIndividual(this, cod_plan, cod_cliente, integrante.ORDEN)'`;
  `listarPlanesIndividualesAsignados()` tilda los asignados; `agregarPlanIndividual()` al destildar
  manda `PORDEN: orden` (el `ORDEN` del integrante).

## Goals / Non-Goals

**Goals:**
- Que el borrado identifique la línea de plan correcta con el dato que ya devuelve el backend
  (`ORDEN_PLAN`), sin tocar el SP de borrado compartido.
- Que la lista de asignados funcione con N planes por integrante.

**Non-Goals:**
- Cambiar `PROC_DELETE_ADIC_IND`, `PROC_INSERT_ADIC`, `PROC_GET_ADIC_IND` ni la firma de algún
  webservice.
- Refactorizar el resto de `FORM_SCRIPTS` (p. ej. los `alert()` existentes en otros callbacks).
- Planes grupales (`quitarPlanGrupal` / `ws_crm_eliminar_plan_grupal`).

## Decisions

### D1. Corregir el llamador (JS), no `PROC_DELETE_ADIC_IND`
El SP ya fue "corregido" una vez para filtrar por `ORDEN_DET_CFG` y así lo usan 4 formularios más.
Volver a filtrar por `ORDEN` rompería esos formularios, y además borraría **todos** los planes del
integrante (no uno). Alternativa descartada: agregar `PCOD_PLAN` al SP → cambio de firma (riesgo
ALTO sobre 5 consumidores) sin necesidad, porque `ORDEN_PLAN` ya identifica la fila.

### D2. `PROC_GET_TODOS_ADIC_IND` con `FOR SELECT` anidado sobre `PROC_GET_ADIC_IND`
Reemplazar el `SELECT ... INTO` por `FOR SELECT ... FROM PROC_GET_ADIC_IND(...) INTO ... DO
SUSPEND;`. Misma firma y mismas columnas de salida (con `NOMBRE_PLAN` ampliado a `VARCHAR(80)`, igual
que en `PROC_GET_ADIC_IND`, decidido al aplicar el script); único consumidor es este
formulario. Se mantiene la delegación a `PROC_GET_ADIC_IND` (acceso vía SP) en vez de reescribirlo
como un `JOIN` set-based directo contra las tablas temporales: menos superficie de cambio y conserva
la lógica de nombre/importes en un solo lugar. Se agrega el encabezado de comentario
(`Nombre`/`Descripción`/`Última modificación`) según `firebird-conventions`. La asignación a
`MONTO_SEGURO_VIDA` (hoy no se selecciona, siempre `NULL`) se incorpora al `INTO` ya que
`PROC_GET_ADIC_IND` la expone; no cambia columnas.

### D3. `ORDEN_PLAN` guardado como data-attribute del checkbox
En `listarPlanesIndividualesAsignados()`: primero limpiar el atributo `data-orden-plan` de todos los
checkboxes `[id^="planIndiv-"]` (y destildarlos junto con su `txtDatosPlanIndividual-*`), después
por cada fila devuelta tildar el checkbox y setear `data-orden-plan = item.ORDEN_PLAN`. Uso de
jQuery `.attr()` (DOM solo con jQuery, según `jk3-javascript-conventions`). Se prefiere `.attr()`
sobre `.data()` para evitar la caché interna de `.data()` y poder inspeccionarlo en el DOM.
Alternativa descartada: pedir el `ORDEN_PLAN` al backend en el momento de destildar (llamada extra
por click y lógica duplicada de "buscar plan por `COD_PLAN`").

La limpieza previa resuelve dos cosas: tras un borrado el SP renumera `ORDEN_DET_CFG`, así que los
valores viejos quedarían desfasados; y hoy la función nunca destilda, solo tilda.

### D4. `agregarPlanIndividual()` al destildar
Leer `$(checkbox).attr("data-orden-plan")`. Si no hay valor → no llamar a
`crmEliminarPlanIndividual`, `BSAlert` informando que no se pudo identificar el plan, y refrescar con
`listarPlanesIndividualesAsignados()`. Si hay valor → `PORDEN: parseInt(ordenPlan)`. El parámetro
`orden` de la función se sigue usando para el alta (`crmAgregarPlanIndividual` sí espera el `ORDEN`
del integrante) y para el id del `txtDatosPlanIndividual-*`. El código reemplazado se comenta con
fecha, no se borra.

## Risks / Trade-offs

- [Clicks rápidos sobre varios checkboxes del mismo integrante antes de que termine el refresco →
  el segundo borrado usa un `ORDEN_PLAN` previo a la renumeración y puede borrar otro plan] →
  deshabilitar los checkboxes `[id^="planIndiv-"]` mientras dura la operación de alta/baja y
  rehabilitarlos al terminar el refresco.
- [`PROC_GET_TODOS_ADIC_IND` ahora puede devolver más filas que antes] → el único consumidor
  (este `FORM_SCRIPTS`) ya itera con `forEach`; no hay otros consumidores según `JKMT_DONDE_SE_USA`.
- [`JKMT_DONDE_SE_USA` es búsqueda de texto y solo ve la última versión de cada evento] → aceptado;
  se valida con el script aplicado en DESARROLLO antes de subir.

## Migration Plan

1. Aplicar el script de `PROC_GET_TODOS_ADIC_IND` (tras confirmación) y verificar con la
   configuración `651904`.
2. Editar `FORM_SCRIPTS` y compilar.
3. Rollback: el script incluye como comentario la versión anterior del SP; el evento se revierte
   desde el historial de versiones de `PROCESOS_SISTEMAS_EVENTOS`.
