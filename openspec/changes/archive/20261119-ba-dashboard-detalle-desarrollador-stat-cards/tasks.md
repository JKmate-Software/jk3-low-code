## 1. Base de datos — procedure nuevo

- [x] 1.1 Confirmar contra `dependencias/dependencias.json` y `TIPO_ASIGNACION_JK3` cuál es el
  filtro exacto de "tipo atención" a excluir (mismo criterio que ya excluye el texto auxiliar de
  ejemplo "las de atención no se cuentan"), y documentarlo como comentario en el SQL del paso 1.2.
  Confirmado: no es una categoría de `TIPO_ASIGNACION_JK3` (no existe fila "Atención" ahí); el
  criterio real es `ASIGNACION_JK3.NRO_TICKET IS NOT NULL` (asignación ligada a un ticket).
- [x] 1.2 Escribir el script del nuevo stored procedure `PROC_GET_BACKLOG_DASH_X_DES` en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/PROC_GET_BACKLOG_DASH_X_DES.sql` (contrato
  `RESULTADO`/`MENSAJE_ERROR` + `PENDIENTE_POR_INICIAR`/`INICIADO`/`REABIERTA` INTEGER, filtrando
  por `COD_DESARROLLADOR_RESP`, excluyendo asignaciones de tipo "atención" y las ya cerradas —ver
  Decisions de `design.md`), y verificar que el archivo quedó en `pendientes/` (no en `aplicados/`).
- [x] 1.3 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
  ejecutarlo contra la base. Solo tras la confirmación: ejecutarlo (si se puede, vía `query_database`
  del MCP `jk3-*`) y mover el archivo a
  `db-scripts/dashboardDetallexDesarrollador/aplicados/AAAAMMDD-PROC_GET_BACKLOG_DASH_X_DES.sql`;
  si no se puede ejecutar desde acá, pedirle al desarrollador que lo corra manualmente y mover el
  archivo recién cuando confirme que lo aplicó.
  El desarrollador lo ejecutó manualmente; verificado contra `RDB$PROCEDURES` que
  `PROC_GET_BACKLOG_DASH_X_DES` ya existe. Movido a
  `db-scripts/dashboard_detallex_desarrollador/aplicados/20261119-PROC_GET_BACKLOG_DASH_X_DES.sql`.

## 2. Webservice y dependencia

- [x] 2.1 Dar de alta el webservice con `crear_webservice_desde_procedure` pasando
  `nombreProcedure: "PROC_GET_BACKLOG_DASH_X_DES"` (linkea al formulario en la misma llamada) y
  verificar en la respuesta que `reutilizado: false` (o `true` si ya existía) sin error.
  `reutilizado: false`, código 17077109, linkeado a 170771187.
- [x] 2.2 Confirmar que el webservice quedó declarado en
  `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/dependencias/dependencias.json` (lo
  agrega `crear_webservice_desde_procedure`; si no aparece, linkearlo manualmente con
  `linkear_webservice_formulario` tras mostrar la tabla de detección y pedir confirmación).
  Confirmado, aparece en `dependencias.json` (líneas 24-25).

## 3. Plantilla — colores centralizados

- [x] 3.1 Agregar 3 claves nuevas a `COLORES_METRICA_STATCARD` en
  `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (`backlog-pendiente-iniciar`,
  `backlog-iniciado`, `backlog-reabierta`, con los colores decididos en `design.md`), con el mismo
  comentario de referencia al formulario/tarea que ya usan las entradas vecinas, y verificar que no
  se tocó ninguna clave existente del diccionario.

## 4. Formulario — estructura y eventos

- [x] 4.1 Con `modificar_control` sobre `HTMLBOX_TAREAS_BACKLOG` (`#170772705`): cambiar la clase
  del `<span>` auxiliar de `mb-3` a `my-2`; cambiar la clase del `<p>` de título de cada una de las
  3 stat-cards de `mb-1` a `my-2`; quitar el `style="border-top: ..."` inline de cada una de las 3
  stat-cards y agregar `data-stat-metrica="backlog-pendiente-iniciar"` /
  `"backlog-iniciado"` / `"backlog-reabierta"` respectivamente; reemplazar la tercera stat-card
  ("Bloqueada" → "Reabierta", `id="backlog-bloqueada"` → `id="backlog-reabierta"`, quitando la
  clase `text-danger` ya que el color ahora lo da `--card-accent`); reemplazar el contenido del link
  "Ver en el tablero de tareas ->" por `<div class="icon-corner-down-right"></div>` + el texto, sin
  la flecha; quitar el `border-top` del `<div>` que envuelve ese link.
  Hecho vía `modificar_control`; los 3 valores quedaron en `-` como placeholder inicial (los pinta
  el evento onLoad en 4.2).
- [x] 4.2 Editar el `.js` de evento `onLoad`/`SCRIPT` ya existente en `eventos/` que pinta este
  panel: reemplazar el pintado de los valores de ejemplo (5/4/1) por una llamada a
  `WebserviceJKMT.Ejecutar()` sobre el webservice de `PROC_GET_BACKLOG_DASH_X_DES` con
  `cod_desarrollador`/`cod_usuario` del desarrollador seleccionado, pintando `"-"` en cada stat-card
  mientras no haya respuesta o no haya dato para ese estado, y repintando también al cambiar
  `COMBO_DESARROLLADOR` (mismo patrón ya usado para "Tickets donde es responsable").
  Agregada `cargarPanelTareasBacklog()` en `170771187-FORM_SCRIPTS.js` (mismo patrón que
  `cargarPanelTicketsResponsable`), llamada desde `170771187-FORM_onLoad.js` y desde
  `170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js`.
- [x] 4.3 Compilar con `compilar_y_previsualizar` y, con lectura fresca de `form.json`/`form.html`,
  verificar: las clases `my-2` en el `<span>` y los 3 `<p>` de título; los 3 `data-stat-metrica`
  nuevos sin ningún `style="border-top"` inline en esas 3 cards; el `<div class="icon-corner-down-
  right">` antes del texto del link; y que el `<div>` que envuelve el link ya no tiene `border-top`.
  `compilar_y_previsualizar` devolvió `exitoso: true`; `form.html` releído en frío confirma los 5
  puntos (primera lectura justo después de compilar mostró el HTML viejo por latencia del VFS —
  una segunda lectura unos segundos después ya mostró el HTML actualizado).

## 4-bis. Correcciones post-implementación (confirmadas en vivo con el desarrollador)

- [x] 4.4 Corregir `PROC_GET_BACKLOG_DASH_X_DES`: se confirmó con datos reales que el filtro
  `NRO_TICKET IS NULL` de 1.1/1.2 estaba mal — el desarrollador verificó 4 asignaciones reales en
  `INICIADA` (2 con ticket, 2 sin ticket) que debían contar las 4 como backlog. Se quita ese filtro
  (una tarea de backlog sigue siéndolo aunque esté ligada a un ticket) y se agrega la columna
  `TOTAL_TAREAS` (todas las asignaciones del desarrollador como responsable, sin contar
  `FINALIZADA` ni `FINALIZA DESARROLLO`) para el punto 4.5. Script:
  `db-scripts/dashboard_detallex_desarrollador/aplicados/20261119-alter_proc_get_backlog_dash_x_des_sin_filtro_ticket.sql`
  (ejecutado por el desarrollador, confirmado contra `RDB$PROCEDURE_PARAMETERS`).
- [x] 4.5 A pedido del desarrollador: el texto auxiliar del panel deja de ser 100% de ejemplo.
  Se quita la frase "- las de atención no se cuentan" (quedó "`N` tareas - límite de 4 en curso")
  y el "10" pasa a ser `TOTAL_TAREAS` real, pintado por `cargarPanelTareasBacklog()` en
  `#backlog-total-tareas`. "límite de 4 en curso" sigue siendo de ejemplo (no pedido). Ver
  `design.md`/`specs/.../spec.md` actualizados para reflejar esto (ya no es Non-Goal).
- [x] 4.6 A pedido del desarrollador: el ícono y el texto del link "Ver en el tablero de tareas"
  deben quedar siempre en la misma línea — se agrega `d-inline-flex align-items-center gap-1` a la
  clase del `<a>` (antes dependía de que el `<div>` del ícono no hiciera salto de línea por
  casualidad). Recompilado y verificado en `form.html`.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): actualizar/crear
  `playwright/specs/dashboardDetallexDesarrollador.spec.js` cubriendo: el panel "Sus tareas del
  backlog" muestra 3 stat-cards tituladas "Pendiente por iniciar"/"Iniciado"/"Reabierta" (ya no
  "Bloqueada"); cada una resuelve su color vía `--card-accent` (no tiene `style="border-top"`
  inline); el link al tablero de tareas muestra el ícono `icon-corner-down-right` antes del texto, en
  la misma línea; el texto auxiliar muestra `TOTAL_TAREAS` real ("N tareas - límite de 4 en curso");
  y los valores pintados no son los de ejemplo hardcodeados (5/4/1) sino los que devuelve
  `PROC_GET_BACKLOG_DASH_X_DES` para el desarrollador logueado en el fixture de test, incluyendo
  recálculo al cambiar `COMBO_DESARROLLADOR` y el método en la lista de webservices permitidos.
  Corrido con `npm test -- specs/dashboardDetallexDesarrollador.spec.js -g "..."` (solo los 4 tests
  tocados, no la suite completa): 4 passed.
- [x] 5.2 Verificación manual: pedirle al desarrollador una captura del panel ya compilado,
  confirmando visualmente el spacing (`my-2`), los 3 colores distintos de las stat-cards, el ícono
  del link y la ausencia de `border-top` en el contenedor del link.
  Confirmado explícitamente por el desarrollador: spacing, los 3 colores, ícono+texto en la misma
  línea, sin `border-top`, y "N tareas - límite de 4 en curso" con un número real.
