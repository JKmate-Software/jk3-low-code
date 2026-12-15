## 1. Investigación previa

- [x] 1.1 Releer el browser/webservice usado por `abm/detalleTicket` y confirmar el valor/columna
  exacto que identifica el estado "pendiente" de un presupuesto en
  `PRESUPUESTOS`/`DET_PRESUPUESTOS`, y documentarlo (comentario en el script SQL de la tarea 2.1)
  para que el criterio quede trazable.
  **Hallazgo:** no existen `PRESUPUESTOS`/`DET_PRESUPUESTOS`. El webservice real es
  `PROC_GET_PRES_TICKET_PORTAL` (dependencia de `170421176-detalleTicketInterno`), que arma el
  estado comparando `RECLAMOS_COMPROBANTES.APROBADO` contra `NULL`/`0`/`1`: pendiente es
  `APROBADO IS NULL`. Ver corrección registrada en `design.md`.
- [x] 1.2 Confirmar con `get_dependencies`/`extract_ddl` la estructura real de
  `PRESUPUESTOS`/`DET_PRESUPUESTOS` y la firma completa (parámetros y columnas de salida) de
  `PROC_GET_TICKETS_ADMIN_PORTAL` antes de escribir el `ALTER PROCEDURE`.
  **Hallazgo:** `extract_ddl` contra la base confirma `RECLAMOS_COMPROBANTES` (`COD_RECLAMO`,
  `APROBADO` SMALLINT nullable, FK compuesta a `COMPROBANTES`) y `COMPROBANTES` (`ANULADO`
  SMALLINT, FK a `TIPOS_COMPROBANTES` vía `COD_TIPO_COMPROBANTE`). La firma de
  `PROC_GET_TICKETS_ADMIN_PORTAL` en vivo coincide exactamente con
  `dependencias/webservices/PROC_GET_TICKETS_ADMIN_PORTAL.md`.

## 2. Cambio de base de datos (SP)

- [x] 2.1 Escribir el script `ALTER PROCEDURE PROC_GET_TICKETS_ADMIN_PORTAL` en
  `db-scripts/misTicketsInterno/pendientes/agregar-tiene-presupuesto-pendiente.sql`, agregando la
  columna de salida `TIENE_PRESUPUESTO_PENDIENTE SMALLINT` calculada con el criterio confirmado en
  1.1, sin modificar ningún parámetro ni columna existente del SP.
- [x] 2.2 Correr `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN => 'PROC_GET_TICKETS_ADMIN_PORTAL')` (vía
  `query_database`) y verificar que ningún consumidor listado se vea afectado por la columna
  nueva (riesgo BAJO esperado por ser solo un agregado); si aparece algo inesperado, pausar y
  consultar al desarrollador antes de seguir.
  **Nota:** la función `JKMT_DONDE_SE_USA` dio error en esta instancia; se usó `get_dependencies`
  (tool MCP nativa, mismo propósito de análisis de impacto) como alternativa. Resultado:
  `usedBy: {}` -- ningún procedure/trigger/vista de BD consume `PROC_GET_TICKETS_ADMIN_PORTAL`. El
  único consumidor es el webservice homónimo del propio formulario `misTicketsInterno` que este
  change modifica. Riesgo confirmado BAJO.
- [x] 2.3 Pedir confirmación explícita del desarrollador para aplicar el script; si el agente
  puede ejecutarlo (`query_database`), aplicarlo tras la confirmación y mover el archivo a
  `db-scripts/misTicketsInterno/aplicados/<AAAAMMDD>-agregar-tiene-presupuesto-pendiente.sql`; si
  no puede, esperar que el desarrollador confirme que lo aplicó manualmente y recién entonces
  mover el archivo.
  **Hecho:** el desarrollador lo ejecutó manualmente y confirmó ("ya lo corri yo"). Verificado con
  `extract_ddl` que `PROC_GET_TICKETS_ADMIN_PORTAL` en la base ya trae `TIENE_PRESUPUESTO_PENDIENTE`
  en el `RETURNS`. Archivo movido a
  `db-scripts/misTicketsInterno/aplicados/20261009-agregar-tiene-presupuesto-pendiente.sql`.

## 3. Pintado de fila en la grilla

- [x] 3.1 Ubicar el browser/control de grilla que alimenta `abm/misTicketsInterno` (ver
  `obtener_estado_formulario` del formulario `170421179-misTicketsInterno`) y verificar si ya
  tiene un evento `ONPINTARCELDA`.
  **Hallazgo:** `GRID_MISTICKETS` es un `SELGRID` (`COD_TIPO_CONTROL=20`) nativo del formulario, sin
  browser asociado. Se llena enteramente desde `eventos/170421179-FORM_SCRIPTS.js`
  (`armarFilasGrilla` construye cada fila, `renderizarGrillaTickets` llama a
  `FuncionesGrillas.llenarGrillaConPost`). No existe evento `ONPINTARCELDA` ni aplica crearlo (no
  hay columna de grilla server-side a la que atarlo). Ver corrección en `design.md`.
- [x] 3.2 Si el evento `ONPINTARCELDA` ya existe, editar directamente su `.js` en `eventos/` para
  aplicar `background: #fffdf0` cuando `TIENE_PRESUPUESTO_PENDIENTE` del registro de la fila sea
  `1`, terminando con `return valor;`. Si no existe, crearlo con `crear_evento_columna_grilla`
  (o `crear_evento_control`, según a qué nivel esté definido el pintado en este browser),
  persistiendo el JS en la misma llamada.
  **Hecho (mecanismo real, ver 3.1) -- recorrido largo hasta la solución final, documentado porque
  varios intermedios se descartaron tras verificar contra la instancia real:**
  1. Intento 1: pintar el `<tr>` después de `llenarGrillaConPost` con `FuncionesGrillas.pintarFila`.
     Sin efecto (confirmado a mano en consola).
  2. Intento 2: pintar el `<tr>` por jQuery vía un `data-cod-reclamo` nuevo en el span de
     `COD_RECLAMO`. Tampoco pintaba nada -- causa real: `llenarGrillaConPost` renderiza de forma
     ASÍNCRONA (confirmado instrumentando la tool: 0 filas en el `<tbody>` justo después de
     invocarla, 10 recién en su callback `moverBusqueda`). Fix: mover el pintado adentro de ese
     callback -- funcionó para carga inicial y filtros.
  3. Encontrado por el desarrollador: con paginado (nativo de DataTables, 432 tickets cargados de
     una) el pintado desaparecía. Causa: `FuncionesGrillas.obtenerFila(id, índice)` usa el índice
     GLOBAL del dataset completo, no la posición visible de la página actual.
  4. El desarrollador sugirió usar el evento `ONPINTARCELDA` que "ya tiene el diseñador". Se creó
     con `crear_evento_columna_grilla` sobre la columna `COD_RECLAMO` (`idGrilla=17042216`,
     `ordenColumna=1`) -- pero se confirmó que la función ni se registra en la página
     (`typeof CONTROL_GRID_17042216_1_ONPINTARCELDA === 'undefined'`): no aplica a esta grilla
     porque se llena 100% por JS manual, no por binding declarativo de columnas. Evento dejado
     como no-op (`return valor;`, sin tool para eliminarlo).
  5. Intento con un `MutationObserver` sobre el contenedor de la grilla, repintando con
     `FuncionesGrillas.obtenerFila`/`data-cod-reclamo` en cada redraw real del DOM. **Causó que el
     render de la grilla se colgara (timeouts de 45s, reproducido 2 veces)** al cambiar de página o
     de orden -- revertido de inmediato y recompilado antes de seguir investigando, por el riesgo de
     dejar la instancia real degradada.
  6. **Solución final (sugerida por el desarrollador):** en vez de pintar por fuera después de
     insertar la fila, hornear el `background` directamente en el HTML de CADA columna dentro de
     `armarFilasGrilla` (el mapeo que ya arma cada celda, antes de llenar la grilla). Al estar
     horneado en los datos de la fila desde el origen, sobrevive a cualquier camino de redraw
     (inicial, filtros, paginado nativo) sin depender de cuándo/cómo se vuelva a dibujar.
  7. Ajuste visual: el primer intento ponía el `background` en el `<span>` interno de cada columna
     (se veía mal, parches angostos en vez de la celda completa). Corregido envolviendo el HTML ya
     armado de cada columna en un único `<div style="background:#fffdf0; display:flex;
     align-items:center; height:100%; margin:-0.75rem; padding:0.75rem;">` (margen negativo = padding
     de celda de Bootstrap `.table td`, para que el color llegue hasta el borde real de la celda sin
     estirar el tamaño visual de badges/texto internos). Verificado en vivo: `#T-74590` se pinta de
     borde a borde en cada columna, sin huecos; el resto de las filas no cambia.
  8. **Corrección final del desarrollador:** pidió revertir el baked-background (6/7) y usar en
     cambio `ONPINTARCELDA`, mostrando como referencia el formulario propio
     `1600113926-control_horarios_desarrolladores`, que ya lo usa para pintar filas. Revisando el
     código fuente real de la plataforma incluido en ese formulario
     (`api/cFuncionesGrillas.js`), se encontró la causa de que el intento 4 fallara: el motor busca
     `window[ID_GRILLA.toUpperCase() + "_ONPINTARCELDA"]` -- un evento **a nivel de toda la grilla**
     (`COD_TIPO_EVENTO=4000` sobre el control grilla, vía `crear_evento_control`), no por columna
     (`crear_evento_columna_grilla`, lo que se había probado en el intento 4). El formulario de
     referencia usa exactamente este patrón: `onPintarCelda` dispara (con debounce por
     `setTimeout`) un loop sobre `FuncionesGrillas.data(id).filas` pintando con
     `FuncionesGrillas.pintarFila(id, color, idx)` cada fila que matchea una condición -- `idx` ahí
     es el índice GLOBAL del dataset (mismo con el que `pintarFila` indexa internamente vía
     `DataTable().rows(idx)`), por lo que si se usa el índice que la propia plataforma entrega
     (parámetro `fila` del evento, no un índice del DOM armado a mano) el problema de "paginado
     usa índice global" del intento 3 queda resuelto por construcción.
     Implementación final: se revirtió 6/7 (ningún cambio en `armarFilasGrilla`) y se creó
     `crear_evento_control(17042216, "onPintarCelda", ...)` sobre el control `GRID_MISTICKETS`
     mismo (no sobre una columna) -- generó la función `GRID_MISTICKETS_ONPINTARCELDA`
     (`eventos/170421179-17042216-GRID_MISTICKETS_ONPINTARCELDA.js`), que usa el parámetro `item`
     (la fila completa) para chequear `TIENE_PRESUPUESTO_PENDIENTE === 1` y el parámetro `fila`
     (el índice real que entrega el evento) para `FuncionesGrillas.pintarFila('GRID_MISTICKETS',
     '#fffdf0', fila)`, con un `setTimeout(…, 0)` igual que el formulario de referencia. El evento
     de columna creado en el intento 4 (`CONTROL_GRID_17042216_1_ONPINTARCELDA`) queda como no-op
     inofensivo (sin tool para eliminarlo).
  Pendiente: confirmación visual del desarrollador sobre este mecanismo final (carga inicial y
  paginado nativo de DataTables).
- [x] 3.3 Correr `compilar_y_previsualizar` y, con una lectura fresca de `form.json`/`form.html`
  del formulario `170421179-misTicketsInterno`, verificar que el evento quedó persistido con el
  código esperado.
  **Hecho:** `compilar_y_previsualizar(170421179)` devolvió `exitoso: true`. Lectura fresca de
  `eventos/170421179-FORM_SCRIPTS.js` confirma el bloque de pintado agregado en
  `renderizarGrillaTickets`. `form.html` se regeneró correctamente (`GRID_MISTICKETS` presente); el
  código de eventos JS no se inlinea en `form.html` (se sirve aparte en runtime), por eso la
  verificación de ese archivo puntual fue sobre `.js`, no sobre `form.html`.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): actualizar o crear
  `playwright/specs/misTicketsInterno.spec.js` cubriendo los tres escenarios de
  `specs/misTicketsInterno/fila-presupuesto-pendiente/spec.md` (ticket sin presupuestos, ticket
  con presupuestos sin ninguno pendiente, ticket con al menos un presupuesto pendiente) y
  verificando el color de fondo `#fffdf0` de la fila correspondiente.
  **Hecho (con nota):** agregados 2 tests (no 3) a `misTicketsInterno.spec.js`. Los 3 escenarios de
  spec.md pertenecen al Requirement de `PROC_GET_TICKETS_ADMIN_PORTAL` (SP) -- desde el cliente, que
  acá mockea la respuesta del webservice, "sin presupuestos" y "con presupuestos sin ninguno
  pendiente" llegan como el mismo valor (`TIENE_PRESUPUESTO_PENDIENTE = 0`), indistinguibles para
  Playwright. Los 2 tests agregados cubren los 2 escenarios reales del Requirement de pintado
  (0/ausente -> no se pinta, 1 -> se pinta con `#fffdf0` sin importar `ESTADO`); el criterio SQL del
  SP ya se verificó manualmente contra la base en la tarea 1.1/2.1. **Ejecutado:** `npm test --
  specs/misTicketsInterno.spec.js` -- los 28 tests del spec pasaron (incluidos los 2 de pintado,
  `misTicketsInterno.spec.js:790` y `:801`), 5.7m, exit code 0.
- [x] 4.2 Verificación manual: con el desarrollador, confirmar visualmente (captura o descripción
  explícita) que una fila con presupuesto pendiente real en la instancia se ve pintada con
  `#fffdf0` y que el resto de las filas no cambia.
  **Hecho:** el desarrollador confirmó haber verificado manualmente que el mecanismo final
  (`ONPINTARCELDA` sobre `GRID_MISTICKETS`, intento 8 de 3.2) funciona en la instancia real --
  fila con presupuesto pendiente pintada con `#fffdf0`, resto de las filas sin cambios.
