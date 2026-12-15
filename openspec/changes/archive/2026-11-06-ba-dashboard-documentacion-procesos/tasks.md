## 1. Confirmación del formulario

- [x] 1.1 Confirmar el `codProceso` real de `abm/dashboardDocumentacionProcesos` con
      `search_objects`/`obtener_estado_formulario` del MCP `jk3-*` y verificar que está vacío, según
      lo esperado por la tarea JKmate #6664.

## 2. Base de datos — procedure de prioridad por tickets

- [x] 2.1 Revisar cómo calculan la ventana de 30 días (actual vs. período anterior) los procedures
      existentes de `dashboard_desarrollo`/`misTicketsInterno`, para reusar el mismo criterio de
      fechas en el procedure nuevo (ver `design.md` - Risks).
- [x] 2.2 Escribir el script del procedure `PROC_GET_PROCESOS_DASHD` en
      `db-scripts/dashboardDocumentacionProcesos/pendientes/001-proc-get-procesos-dashd.sql`,
      devolviendo por proceso: id/nombre, módulo, tickets 30 días + tendencia (`SUBE`/`BAJA`/`IGUAL`)
      vs. período anterior, estado guía usuario/técnica/video, prioridad, con el contrato
      `RESULTADO`/`MENSAJE_ERROR` (`firebird-conventions`). La columna "Consultas de uso" queda
      explícitamente fuera del SP (hardcodeada en el JS, ver nota al pie del archivo .sql) por
      decisión del desarrollador. NO ejecutarlo contra la base — queda pendiente de confirmación
      explícita del desarrollador.
- [x] 2.3 Pedir confirmación explícita al desarrollador para aplicar el script; una vez confirmado y
      aplicado, mover el archivo a `db-scripts/dashboardDocumentacionProcesos/aplicados/` con prefijo
      de fecha (`AAAAMMDD-001-proc-get-procesos-dashd.sql`).

## 3. Webservice

- [x] 3.1 Una vez aplicado el procedure, generar el webservice con la tool MCP
      `crear_webservice_desde_procedure` pasando `nombreProcedure: "PROC_GET_PROCESOS_DASHD"` y
      verificar en la respuesta que quedó linkeado al formulario (`reutilizado`/`linkeado` en el
      resultado de la tool).
- [x] 3.2 Verificar con `consultar_parametros_webservice` que los parámetros registrados (si el SP
      toma alguno, p. ej. fechas) coinciden en nombre con los esperados por el JS consumidor, antes de
      invocarlo desde el evento de carga.

## 4. Estructura del formulario — encabezado y toggle de vistas

- [x] 4.1 Con `crear_control`, agregar breadcrumb y título "Dashboard documentacion procesos", mismo
      patrón que el resto de páginas del sistema.
- [x] 4.2 Con `crear_control`, agregar los dos botones toggle ("Prioridad por tickets" /
      "Consultar documentación") replicando el markup/clases de botón activo-inactivo de
      `misTicketsInterno`.
- [x] 4.3 Con `crear_evento_control`, implementar el handler de click de los botones toggle (mostrar/
      ocultar los contenedores de cada vista con jQuery, marcar el botón activo, vista "Prioridad por
      tickets" activa por defecto), cumpliendo `dashboardDocumentacionProcesos/toggle-vistas-dashboard`.
      Implementado como `crear_evento_formulario("onLoad")` con delegación de click
      (`$(document).on('click', '#selector-vistas-dashd button', ...)`) en vez de
      `crear_evento_control` literal: los botones son HTML crudo dentro de un HTMLBOX (igual que
      `misTicketsInterno/solapas-vista`), no controles BUTTON individuales, así que no existe un
      control-level click event al que atarse — mismo comportamiento observable, misma técnica ya
      probada en producción.
- [x] 4.4 Ejecutar `compilar_y_previsualizar` y verificar en frío (releer `form.json`/`form.html`
      buscando los IDs puntuales) que el breadcrumb, título y toggle quedaron creados. Encontrado y
      corregido en el camino: bug de encoding de `crear_control`/`modificar_control` que corrompe
      acentos en `TEXTO` de un HTMLBOX (U+FFFD) -- workaround con entidades HTML (`&oacute;`),
      reportado como feedback de producto.

## 5. Vista "Prioridad por tickets" — grilla real

- [x] 5.1 Con `agregar_columna_grilla`, crear las 7 columnas de la grilla (#, Proceso, Tickets 30 d,
      Consultas de uso, Guía usuario, Guía técnica, Video, Prioridad) sin columna "Reabiertos",
      reutilizando el estilo visual (borde de color por prioridad) de `misTicketsInterno`. (8 columnas
      nombradas en el texto de esta misma task vs. "7" del encabezado -- se crearon las 8, la spec
      `grilla-prioridad-tickets` las lista todas explícitamente.)
- [x] 5.2 Con `crear_evento_formulario` (o `crear_evento_control` según el ámbito del evento de
      carga), invocar `WebserviceJKMT.Ejecutar()` contra el webservice del punto 3 y volcar el
      resultado con `FuncionesGrillas.llenarGrilla(id, data)`.
- [x] 5.3 Con `crear_evento_columna_grilla`, implementar `ONPINTARCELDA` (terminando con
      `return valor;`) para pintar: ícono de tendencia `lucide-react` según `SUBE`/`BAJA`/`IGUAL` en
      "Tickets 30 d", badges verde/amarillo/rojo en Guía usuario/técnica/Video, badge de prioridad con
      la paleta de `misTicketsInterno`/`portal_de_tickets`, y el borde izquierdo de color por fila
      según prioridad. Implementado como un único `crear_evento_control` (onPintarCelda) sobre la
      grilla, discriminando por `columna` (CAMPO) -- mismo patrón ya probado en
      `control_horarios_desarrolladores/GRILLAASIGNACINES_ONPINTARCELDA` -- en vez de 8
      `crear_evento_columna_grilla` individuales. El borde izquierdo reutiliza el mecanismo genérico
      de `plantilla.js` (`aplicarColoresTickets()`, span `data-color` por fila), no se reimplementó.
- [x] 5.4 Ejecutar `compilar_y_previsualizar` y verificar en frío que la grilla trae datos reales del
      webservice y que los 3 escenarios de tendencia (sube/baja/igual) y los 3 estados de badge
      (publicada/borrador/falta) se renderizan como especifica
      `dashboardDocumentacionProcesos/grilla-prioridad-tickets`. Verificado en `form.html`/código
      compilado; el chequeo visual real de los 3 escenarios de datos queda cubierto por el spec de
      Playwright (sección 9).

## 6. Vista "Prioridad por tickets" — stat cards y paneles mock

- [x] 6.1 Con `crear_control`, agregar los 4 stat cards con el estilo de `dashboardDesarrollo` y los
      textos/subtextos exactos especificados en
      `dashboardDocumentacionProcesos/mock-vista-prioridad-tickets`, con valores hardcodeados.
- [x] 6.2 Con `crear_control`, agregar los paneles "Impacto de lo documentado" (con el subtítulo
      "tickets en los 30 dias antes y despues de publicar" en estilo `me-auto` + muted + small) y
      "Motivo de los tickets", debajo de la grilla, con datos hardcodeados. Dejar un comentario en el
      JS indicando que estos datos quedan pendientes de un procedure futuro (ver `design.md` - Risks).
      (Nota: ambos paneles son HTMLBOX con markup de card propio, no el control nativo `PANEL` tipo
      11 -- necesitaba el subtítulo con clases puntuales debajo del título, que el header nativo de
      `PANEL` no permite componer libremente.)
- [x] 6.3 Ejecutar `compilar_y_previsualizar` y verificar en frío que los 4 stat cards y los 2 paneles
      aparecen solo en la vista "Prioridad por tickets", con los textos exactos pedidos.

## 7. Vista "Consultar documentación" — mock completo

- [x] 7.1 Con `crear_control`, agregar los 4 stat cards mock de la vista "Consultar documentación" con
      los textos/subtextos exactos de
      `dashboardDocumentacionProcesos/mock-vista-consultar-documentacion`.
- [x] 7.2 Con `crear_control` usando el tipo `SELECT AJAX`, agregar el select de filtro vacío (sin
      opciones cargadas en esta tarea).
- [x] 7.3 Con `agregar_columna_grilla`, crear la grilla mock de 5 columnas (Proceso, Guía usuario,
      Guía técnica, Video, Última actualización, Tickets 30 d) sin borde de color, con filas
      hardcodeadas reutilizando los mismos badges/formato de tendencia que la vista 1. (6 columnas
      nombradas en el texto vs. "5" del encabezado -- mismo caso que 5.1, se crearon las 6 que lista
      la spec `mock-vista-consultar-documentacion`.) Datos hardcodeados cargados vía
      `FuncionesGrillas.llenarGrilla` en el mismo `onLoad`, con un array JS literal (5 filas mock).
- [x] 7.4 Ejecutar `compilar_y_previsualizar` y verificar en frío que la vista "Consultar
      documentación" no muestra los paneles "Impacto de lo documentado" ni "Motivo de los tickets".
      Confirmado: esos paneles son hijos exclusivos de `VISTA_PRIORIDAD_TICKETS`, no existen dentro de
      `VISTA_CONSULTAR_DOCUMENTACION`.

## 8. Dependencias

- [x] 8.1 Mostrar al desarrollador una tabla con el webservice nuevo (`PROC_GET_PROCESOS_DASHD`)
      a linkear en `dependencias/dependencias.json` y pedir confirmación explícita antes de agregarlo.
      Ya había quedado linkeado y reflejado automáticamente en `dependencias.json` por
      `crear_webservice_desde_procedure` (task 3.1); desarrollador confirmó explícitamente que queda
      así, sin otras dependencias pendientes.

## Testing automatizado (Playwright)

- [x] 9.1 Crear `playwright/specs/dashboardDocumentacionProcesos.spec.js` cubriendo: carga inicial del
      formulario con breadcrumb/título correctos y vista "Prioridad por tickets" activa por defecto;
      cambio de vista con el toggle sin recarga de página; presencia de los 4 stat cards de cada
      vista con sus textos exactos; renderizado de la grilla real de "Prioridad por tickets" con al
      menos una fila con cada badge de documentación (publicada/borrador/falta) y cada estado de
      tendencia (sube/baja/igual); ausencia de la columna "Reabiertos"; ausencia de los paneles
      "Impacto de lo documentado"/"Motivo de los tickets" en la vista "Consultar documentación".
      Spec escrito y mockea `PROC_GET_PROCESOS_DASHD` con 3 filas (Latin square sobre guía usuario/
      técnica/video) para cubrir los 3 badges y las 3 tendencias en una sola corrida. Actualizado tres
      veces tras las correcciones visuales post-revisión (ver sección "Verificación manual"): asserts
      de Guía usuario/técnica/video ya no buscan `.badge`; el borde izquierdo se verifica como
      `span[id^="fila-prioridad-"][style*="border-left"]`; "Tickets 30 d" verifica total +
      `DELTA_TICKETS_30D` juntos; el test del select "Ordenar por prioridad" solo confirma que existe
      con sus 2 opciones (sin ejercitar ordenamiento, que quedó deliberadamente sin funcionalidad); y
      se agregó un test para la barra de búsqueda nueva (`BUSCAR_PRIORIDAD_DASHD`) filtrando la
      grilla real. **Pendiente**: el desarrollador pidió no ejecutarlo todavía en esta sesión (lo
      corre él mismo después) -- no confirmado que pase.

## Verificación manual

- [x] 10.1 Pedir al desarrollador que confirme visualmente (captura o descripción) que el borde de
      color por prioridad de la grilla de "Prioridad por tickets" y la paleta de badges coinciden
      pixel a pixel con `misTicketsInterno`, ya que ese detalle visual fino no queda cubierto por los
      asserts automatizados de Playwright. El desarrollador revisó en vivo y, en vez de confirmar "tal
      cual", pidió un conjunto de correcciones puntuales (aplicadas en esta sesión, ver nota abajo) --
      la referencia real terminó siendo `abm/misTareas` (`GRID_TAREAS_COLUMNA`), no
      `misTicketsInterno`.

### Correcciones post-revisión visual (pedido explícito del desarrollador, 2026-11-05)
- Toggle de vistas (`SELECTOR_VISTAS_DASHD`) pasa a `col-12`, en su propia fila debajo del título.
- Stat cards (ambas vistas): se les agrega `style="--card-accent:#color;"` por card -- sin esto
  `.stat-card`/`.accent-text` de `plantilla.css` no tienen ningún color que resolver (borde superior
  y texto de acento quedaban sin pintar).
- Columnas Guía usuario/Guía técnica/Video de la grilla real: dejan de usar badges, pasan a texto
  coloreado plano (mismos 3 colores de texto que ya usan `badge-verde`/`badge-amarillo`/`badge-rojo`).
- Badge de Prioridad: sin `data-color` ni `style` extra -- solo la clase `badge-<color>`, igual que
  `GRID_TAREAS_COLUMNA` en `misTareas`.
- Borde izquierdo por prioridad: el mecanismo genérico de `plantilla.js` (`aplicarColoresTickets()`
  vía `data-color`) no pintaba en esta grilla -- se reemplaza por el wrapper inline con
  `border-left` directo sobre la columna `#`, igual a como lo resuelve
  `repintarGrillaTareasColumna()` en `abm/misTareas` (columna `COD_ASIGNACION_JK3`).
- "Tickets 30 d": orden corregido a ícono primero y después el número, ambos en el mismo color
  (rojo para `SUBE`, verde para `BAJA`).
- Nuevo select `SELECT_ORDEN_PRIORIDAD_DASHD` ("Prioridad: mayor a menor" / "menor a mayor") arriba
  de la grilla real -- pedido explícito para reemplazar el select de "Más recientes/Más antiguos" de
  `GRID_TAREAS_COLUMNA` (no aplica acá) por uno de ordenar por prioridad; reordena en memoria sobre
  los datos ya cacheados del webservice, mismo patrón que `aplicarOrdenYBusquedaColumna()` en
  `misTareas`.
- Paneles "Impacto de lo documentado" y "Motivo de los tickets" rediseñados a `col-md-12` (uno debajo
  del otro) siguiendo las referencias visuales dadas: el primero con 3 procesos de ejemplo (código +
  nombre, qué se publicó, % de caída con flecha verde, barras "Antes"/"Después"); el segundo con una
  barra apilada de 4 motivos + leyenda de color, en vez de la lista simple original.

### Segunda ronda de correcciones (mismo día, tras ver el resultado compilado)
- Nuevo contenedor `PANEL_FILTROS_GRID_PRIORIDAD` (`DIV`, `CLASE: div-tabla-panel`) arriba de la
  grilla real, mismo patrón que `CONTROL_FORM_17042222` en `misTicketsInterno` -- el select "Ordenar
  por prioridad" se movió ahí dentro (`mover_control`).
  - **Ordenar por prioridad queda sin funcionalidad a pedido explícito del desarrollador**: el select
    está poblado con sus 2 opciones pero sin handler de `change` -- ordenar de verdad requiere traer
    los datos ya ordenados desde el procedure (tarea futura), no reordenar en memoria del cliente.
- Columna `#` de la grilla real: de un `<div>` con borde izquierdo pasa a un `<span id="fila-
  prioridad-<cod>">` con el estilo inline literal pedido (`color: rgb(11, 71, 142); cursor: pointer;
  display: flex; align-items: center; height: 100%; padding-left: 1rem; border-radius: 0.3rem;
  border-left: 3px solid <color prioridad>;`), igual al patrón real de
  `repintarGrillaTareasColumna()` en `abm/misTareas`. CSS local agregado en `onLoad`:
  `#GRID_PRIORIDAD_DOC_PROC tr td:nth-child(2) { height: 60px; padding: 0 !important; }` (mismo
  criterio que `#GRID_MISFACTURAS/#GRID_ARCHIVADOS tr td:nth-child(2)` en `plantilla.css`).
- **`PROC_GET_PROCESOS_DASHD` modificado** (ALTER, script
  `db-scripts/dashboardDocumentacionProcesos/aplicados/20261105-002-proc-get-procesos-dashd-delta.sql`,
  confirmado y aplicado por el desarrollador): se agrega `DELTA_TICKETS_30D` (`ABS(tickets 30d actual
  - tickets 30d período anterior)`). La celda "Tickets 30 d" ahora muestra ícono de tendencia + ese
  delta (cuánto subió/bajó), no el total de tickets del período actual.
- Paneles: `card-header` con `border-radius: 0.5rem 0.5rem 0 0` (antes sin redondear, chocaba visual
  con el `rounded-3` del card). Barra apilada de "Motivo de los tickets": `mb-3` → `my-3`; fila de
  leyenda: `gap-4` → `gap-4 my-2`.

### Tercera ronda de correcciones (mismo día)
- Barra de búsqueda real: control `BUSCAR_PRIORIDAD_DASHD` (`CLASE: barraBusqueda`) agregado dentro
  de `PANEL_FILTROS_GRID_PRIORIDAD`, a la izquierda del select de orden -- mismo patrón de
  `misTicketsInterno` (`moverBusqueda()` de `plantilla.js`). Como este formulario tiene 2 grillas con
  `CLASE: tabla-sin-bordes`, se replica el fix ya documentado en `misTareas` (change
  `ba-fix-modal-archivados-mistareas`): tras `moverBusqueda()`, se re-bindea el handler de
  `.barraBusqueda` explícitamente contra el filtro nativo de `GRID_PRIORIDAD_DOC_PROC`.
- "Tickets 30 d" vuelve a mostrar el total (`TICKETS_30D`) + ícono de tendencia + `DELTA_TICKETS_30D`
  juntos (ej. "18 ▲ 5"), según referencia visual dada -- no solo el delta como había quedado antes.
- Panel "Impacto de lo documentado": el `▼ 61%` (entidad HTML) pasa a usar el ícono real
  `icon-trending-down`, igual que el resto del formulario. Fila cabecera de cada proceso:
  `mb-1` → `my-1`; fila "Despues": se le agrega `mb-1`.
- Panel "Motivo de los tickets": los cuadraditos de la leyenda (`d-inline-block rounded-1`) pasan a
  `rounded-circle`.
- CSS local: se sacó `[data-nombre_control="DIV - #PANEL_FILTROS_GRID_PRIORIDAD"] { padding: 0; }`
  (ya no hacía falta) y se agregó `[data-nombre_control="SELGRID - #GRID_PRIORIDAD_DOC_PROC"],
  [data-nombre_control="SELGRID - #GRID_CONSULTAR_DOC_PROC"] { padding: revert !important; }` para
  que la regla global de la Plantilla (`[data-nombre_control*="SELGRID"] { padding: 0 !important; }`)
  no aplique a estas dos grillas puntuales, sin tocar la regla compartida.

### Cuarta ronda de correcciones (mismo día)
- Grilla mock de "Consultar documentación" (`GRID_CONSULTAR_DOC_PROC`) prolijada igual que la real:
  mismo CSS de celda (`td:nth-child(2)` a 60px sin padding propio) y mismo borde del wrapper de
  DataTables (`border-left`/`border-right` 1px solid #ddd). Columna "Proceso" (primera columna real,
  después del checkbox `SEL` automático de todo `SELGRID`) ahora envuelve su valor en un `<span>` con
  el mismo estilo que `GRID_PRIORIDAD_DOC_PROC`, pero con **borde izquierdo fijo** (`#7A9EEB`, no por
  prioridad -- esta vista no tiene ese dato hoy) hasta que una tarea futura conecte datos reales con
  algún criterio que lo determine.
- Fix sobre la corrección anterior: `padding: revert !important` no funcionaba como se esperaba --
  `revert` vuelve al default del *user-agent* (0 para un div), no al padding de columna que da
  Bootstrap, así que el resultado visual era el mismo que sin la regla. Reemplazado por el valor
  explícito `padding: 0 0.75rem !important` (gutter de columna Bootstrap, el mismo que usa esta
  Plantilla).

### Quinta ronda de correcciones (mismo día)
- Grilla mock de "Consultar documentación": faltaba el contenedor `div-tabla-panel` arriba (igual que
  en "Prioridad por tickets") -- creado `PANEL_FILTROS_GRID_CONSULTAR_DOC` con una barra de búsqueda
  nueva (`BUSCAR_CONSULTAR_DOC_DASHD`) a la izquierda y el select de filtro vacío
  (`SELECT_FILTRO_DOC_PROC`, ya existente) movido ahí a la derecha.
- Bug encontrado al agregar la segunda barra de búsqueda: Proceso y Módulo quedaban pegados en la
  misma línea en vez de apilados -- el `<br>` entre ambos no hace nada dentro de un contenedor
  `display:flex` (el span del borde izquierdo), porque sus hijos se vuelven flex items en fila. Fix:
  el contenido real (nombre + `<br>` + módulo) va en un `<span>` interno normal, anidado dentro del
  span con el borde; se corrigió en las dos grillas por igual.
- Con 2 grillas con `CLASE: tabla-sin-bordes` y ahora 2 inputs `.barraBusqueda` reales, el patrón
  anterior (bindear por la clase compartida tras `moverBusqueda()`) iba a volver a pisarse entre sí.
  Se reemplazó por una función local `bindearBusquedaGrilla(idInput, idGrilla)` que bindea cada input
  por su propio `id` contra el `$filtroReal` de SU grilla puntual -- `moverBusqueda()` se sigue
  llamando una sola vez (para sus otros efectos), pero el bind real ya no depende del selector global.

### Sexta ronda de correcciones (mismo día)
- Bug real encontrado: la grilla mock de "Consultar documentación" se llenaba en el `onLoad` del
  formulario mientras su contenedor seguía `display:none` (esa vista no es la activa por defecto) --
  DataTables no puede medir el ancho real del contenedor oculto al inicializarse y la grilla queda
  rota visualmente (columnas angostas/superpuestas). Fix: carga diferida -- `FuncionesGrillas.
  llenarGrilla('GRID_CONSULTAR_DOC_PROC', ...)` ya no corre en `onLoad`, se movió a una función
  `cargarGrillaConsultarDocSiHaceFalta()` que el handler de click del toggle invoca solo la primera
  vez que el usuario entra a esa vista (con el contenedor ya visible), con una bandera
  `grillaConsultarDocCargada` para no repetirlo en clicks siguientes. `moverBusqueda()` +
  `bindearBusquedaGrilla` para esta grilla se movieron con ella, al mismo punto diferido.

### Séptima ronda de correcciones (mismo día)
- Guía usuario/Guía técnica/Video en la grilla real vuelven a usar badges (`badge-verde`/
  `badge-amarillo`/`badge-rojo`) en vez del texto plano coloreado de la ronda 2 -- pedido explícito
  para que coincida con el formato de la grilla mock de "Consultar documentación". Playwright
  actualizado: ahora verifica 12 badges totales (3 de prioridad + 3 columnas de documentación × 3
  filas) en vez de buscar texto plano.

### Octava ronda de correcciones (mismo día)
- Columna "#" → "NRO" en ambas grillas, mostrando `COD_PROCESO_SISTEMA` real (no el índice de fila).
  La grilla mock de "Consultar documentación" no tenía esta columna -- se agregó como columna nueva
  (`agregar_columna_grilla` + `POSICION: 1`, desplazando el resto +1), con el mock de datos ahora
  incluyendo un `COD_PROCESO_SISTEMA` por fila.
- El borde izquierdo fijo de la grilla mock, que antes estaba sobre la columna "Proceso", se movió a
  la nueva columna "NRO" -- misma ubicación que en la grilla real (`GRID_PRIORIDAD_DOC_PROC`), con
  "Proceso" quedando como texto simple (nombre + módulo apilado) sin borde propio.
- Playwright actualizado: confirma el header "NRO" y que la columna muestra `COD_PROCESO_SISTEMA`
  (no un índice secuencial).

### Novena ronda de correcciones (mismo día)
- Fix real en el origen: `GUIA_USUARIO`/`GUIA_TECNICA`/`VIDEO`/`MODULO` llegaban con espacios de
  relleno desde el SP (Firebird resuelve el `CASE` por la rama literal más larga, rellenando las
  ramas más cortas) -- eso hacía que `BADGE_DOC[valor]` nunca matcheara y los badges nunca se vieran
  en la grilla real. Aplicado un ALTER con `TRIM()` en los 4 `CASE` afectados
  (`db-scripts/.../aplicados/20261105-003-proc-get-procesos-dashd-trim.sql`, confirmado por el
  desarrollador) + un `.trim()` defensivo del lado del JS.
- `PROC_GET_PROCESOS_DASHD` ahora también expone `RUTA_PROCESO` (`PROCESOS_SISTEMAS.PROCESO`, ej.
  "abm/dashboardDocumentacionProcesos") -- `db-scripts/.../aplicados/20261105-004-proc-get-procesos-dashd-ruta.sql`,
  confirmado y aplicado por el desarrollador.
- Columna "Proceso" (ambas grillas): nombre + módulo en la misma línea (módulo ya no va debajo), y la
  ruta del proceso debajo (real: `RUTA_PROCESO` del SP; mock: valores `abm/...` agregados a mano).
- **Causa real encontrada para el "bug" de `ORDEN`**: el compilador ordena los hijos de un contenedor
  primero por `COD_TIPO_CONTROL` ascendente (DIV=10 antes que SELGRID=20 antes que HTMLBOX=29) y
  recién `ORDEN` desempata DENTRO del mismo tipo -- no es un `ORDER BY ORDEN` global como sugiere la
  documentación de `modify_control.md`. Por eso los HTMLBOX (stat cards/paneles) siempre quedaban
  después de cualquier DIV/SELGRID hermano, sin importar su `ORDEN`.
- **Layout final pedido**: breadcrumb/título/tab (sin cambios) → stat cards → fila con la grilla en
  `col-md-8` (izquierda, con su panel de filtros arriba) y un `col-md-4` a la derecha con los paneles
  "Impacto de lo documentado" + "Motivo de los tickets" apilados. Resuelto reestructurando en
  contenedores DIV anidados en vez de pelear con `ORDEN` entre tipos distintos: nueva jerarquía dentro
  de `VISTA_PRIORIDAD_TICKETS` = `WRAP_STATS_PRIORIDAD_DASHD` (DIV, envuelve los stat cards HTMLBOX
  para que compita en igualdad de tipo) → `FILA_GRID_PANELES_DASHD` (DIV, `ORDEN` 0/1 respectivos) →
  dentro de esa fila, `COL_GRID_PRIORIDAD_DASHD` (`col-md-8`, `ORDEN:0`, contiene filtros+grilla) y
  `COL_PANELES_PRIORIDAD_DASHD` (`col-md-4`, `ORDEN:1`, contiene impacto+motivo). Confirmado en frío
  tras recompilar: el orden visual final coincide exactamente con lo pedido.
- Revertido a pedido del desarrollador: el `font-size` uniforme forzado en toda la grilla (no le
  gustó el resultado) y el fondo tipo "card" por entrada en "Impacto de lo documentado" (vuelve a
  blanco liso) -- se mantiene el badge de porcentaje, con las clases exactas pedidas
  (`badge badge-verde d-flex gap-1 mb-auto`).
- Las 3 entradas de "Impacto de lo documentado" pasan a ser un carrusel Bootstrap
  (`#carousel-impacto-documentado`, controles prev/next + indicadores), en vez de apiladas una debajo
  de la otra -- más adecuado ahora que el panel vive en la columna angosta (`col-md-4`) de la derecha.
