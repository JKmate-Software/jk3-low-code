## 1. Datos — ESTADOS_RECLAMOS

- [x] 1.1 Confirmar con el desarrollador y aplicar `db-scripts/mis_tickets/pendientes/20261023-orden-filtro-nuevo.sql`
  (`UPDATE ESTADOS_RECLAMOS SET ORDEN_FILTRO = 0 WHERE COD_ESTADO_RECLAMO = 4`, estado `NUEVO`), con
  su rollback ya preparado en `db-scripts/mis_tickets/rollback/20261023-orden-filtro-nuevo-rollback.sql`.
  No continuar con las tasks 2-4 hasta tener este dato correcto, para poder verificar el orden real en
  la vista previa.

## 2. Plantilla compartida — `ESTILOS_ESTADO`

- [x] 2.1 Editar `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: agregar a `ESTILOS_ESTADO`
  (L712-737) las 3 entradas faltantes, eligiendo una familia de color no usada por un estado
  "cercano" para que se distingan a simple vista:
  - `"NUEVO": { badge: "badge-azul", color: "#7A9EEB" }` (mismo estilo que `INICIADO`, que queda sin
    uso real — ambos representan "recién entró").
  - `"RESUELTO": { badge: "badge-verde", color: "#3E9479" }` (mismo estilo que `FINALIZADO`/
    `PRESUPUESTO APROBADO` — estados de cierre positivo).
  - `"ESPERANDO SU RESPUESTA": { badge: "badge-morado", color: "#7B4DCC" }` (mismo estilo que
    `AGENDADO` — libera `badge-amarillo` para no sobrecargar "en trámite"/"pendiente").
  No tocar ninguna entrada existente del objeto.

## 3. misTickets — dependencia y estructura

- [x] 3.1 `linkear_webservice_formulario` (o `crear_webservice_desde_procedure`, que es idempotente)
  para linkear `PROC_GET_ESTADOS_FILTRO` a `misTickets` (codProceso `170421172`); confirmar que queda
  declarado en `JK3-ADA/Forms/170421172-misTickets/dependencias/dependencias.json`.
- [x] 3.2 `eliminar_control` sobre los 8 controles `BADGE` de estado fijos dentro de
  `CONTROL_FORM_17042226`: `1704274` (badge-iniciados), `1704275` (badge-iniciados-tramite), `1704272`
  (badge-tramite), `1704276` (badge-cancelados), `17042259` (badge-pendientes), `17042258`
  (badge-agendados), `17042260` (badge-presupuesto-aprobados), `17042323` (badge-finalizados). **No**
  tocar `1704273` (`badge-todos`).
- [x] 3.3 `crear_control` de un `DIV` contenedor vacío (ej. `#contenedor-badges-estado`) dentro de
  `CONTROL_FORM_17042226`, inmediatamente después de `badge-todos`, para que el JS lo rellene en
  `onLoad`.

## 4. misTickets — JS

- [x] 4.1 En `eventos/170421172-FORM_ONLOAD.js`: antes de `cargarTickets(filtrosActivos)`, invocar
  `WebserviceJKMT.Ejecutar('PROC_GET_ESTADOS_FILTRO', {}, (resultados) => renderizarBadgesEstado(resultados), (error) => BSAlert(error))`.
- [x] 4.2 En `eventos/170421172-FORM_SCRIPTS.js` (`SCRIPT`, declarar la función ahí): agregar
  `renderizarBadgesEstado(estados)` que, por cada fila `{ COD_ESTADO_RECLAMO, ESTADO }`, arma
  `<span class="badge badge-pill badge-filtro" data-filtro="${ESTADO}">${ESTADO}</span>` y lo appendea
  a `#contenedor-badges-estado`, en el orden recibido (ya viene ordenado por `ORDEN_FILTRO` desde el
  procedure). No duplicar `badge-todos` ni reimplementar el handler de click — el delegado
  `.badge-filtro` de la Plantilla ya cubre los badges nuevos.
- [x] 4.3 Confirmar que `getEstiloEstado`/`ESTILOS_ESTADO` siguen aplicándose igual sobre la columna
  ESTADO de la grilla (línea `el.ESTADO = ...badgeEstado badge ${badge}...`, sin cambios de código ahí
  — el fix de la task 2.1 ya cubre los 3 estados que antes caían en `_default`).

## 5. Compilación y verificación

- [x] 5.1 `compilar_y_previsualizar` sobre `misTickets` (`170421172`).
- [x] 5.2 Releer `form.json`/`form.html` en frío: confirmar que los 8 controles BADGE viejos ya no
  están, que el contenedor nuevo existe, y que `badge-todos` sigue intacto.
- [x] 5.3 Verificación manual en vista previa (captura o descripción explícita del desarrollador):
  - La fila de badges muestra "Todos" + los 6 estados visibles reales en el orden
    `NUEVO, EN TRÁMITE, ESPERANDO SU RESPUESTA, RESUELTO, FINALIZADO, CANCELADO` (tras la task 1.1),
    cada uno con color propio (ninguno gris `_default`).
  - Click en cada badge de estado filtra la grilla por ese `ESTADO` y trae resultados coherentes (o
    grilla vacía si el cliente no tiene tickets en ese estado, pero sin error).
  - Click en "Todos" después de filtrar vuelve a traer todos los tickets del cliente.

## 6. Testing automatizado (Playwright)

- `misTickets` ya está declarado en `playwright/formularios.json` (proceso `misTickets`) — lo cubre el
  spec genérico `playwright/specs/_smoke.spec.js` (abre el formulario, confirma que carga). No hace
  falta un spec puntual: este change no agrega un paso previo (modal, solapa) que el genérico no
  pueda inferir. Correr `npm test -- -g "misTickets"` desde `playwright/` tras compilar.
