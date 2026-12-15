## 1. Base de datos (pendiente de confirmación)

- [x] 1.1 Escribir el script SQL con el nuevo índice `IDX_EVENTOS_COD_RECLAMO ON EVENTOS
      (COD_RECLAMO, FECHA_EVENTO)` (design.md, decisión 5) en
      `db-scripts/misTicketsInterno/pendientes/001-idx-eventos-cod-reclamo.sql`. Verificar
      completado: el archivo existe con el `CREATE INDEX` completo y un comentario indicando motivo
      (soporte de las subconsultas nuevas de `PROC_GET_TICKETS_ADMIN_PORTAL`).
- [x] 1.2 Escribir el script SQL con el `CREATE OR ALTER PROCEDURE PROC_GET_TICKETS_ADMIN_PORTAL`
      modificado (nuevos parámetros `P_ORDEN_POR_AGENDA SMALLINT` y `P_FECHA_AGENDA DATE`, nuevas
      columnas de salida `AGENDA_EVENTO VARCHAR(70)` y `AGENDA_FECHA TIMESTAMP`, subconsultas
      correlacionadas contra `EVENTOS` y `ORDER BY`/`EXISTS` según design.md decisiones 2-4) en
      `db-scripts/misTicketsInterno/pendientes/002-proc-get-tickets-admin-portal-agenda.sql`.
      Verificar completado: el script preserva la firma y el comportamiento de los parámetros
      existentes (`P_COD_CLIENTE`...`P_ESTADO`) sin cambios, y agrega solo lo nuevo.
- [x] 1.3 Mostrarle ambos scripts al desarrollador humano y esperar su confirmación explícita antes
      de aplicarlos contra la base (regla de seguridad de datos del repo). Si el agente puede
      ejecutarlos (`query_database`), hacerlo recién tras la confirmación y mover cada script a
      `db-scripts/misTicketsInterno/aplicados/` con prefijo `AAAAMMDD-`. Si no puede, esperar a que
      el desarrollador confirme que los aplicó manualmente antes de mover los archivos.
      **Nota:** `query_database` de este MCP prohíbe DDL (solo SELECT); no hay tool que ejecute DDL
      directo, así que el desarrollador confirmó y aplicó ambos scripts manualmente. Movidos a
      `aplicados/` con prefijo `20260929-`.

## 2. Dependencia del formulario

- [x] 2.1 Tras aplicar el procedure modificado, releer `PROC_GET_TICKETS_ADMIN_PORTAL` con
      `extract_ddl` y actualizar
      `JK3-ADA/Forms/170421179-misTicketsInterno/dependencias/webservices/PROC_GET_TICKETS_ADMIN_PORTAL.md`
      con la firma/SQL nuevos. Verificar completado: el `.md` refleja los parámetros y columnas de
      salida nuevos.
      **Nota:** el `.md` es de solo lectura (proyección VFS); se actualizó modificando el webservice
      real `PROC_GET_TICKETS_ADMIN_PORTAL` (cod. 1704214, reutilizado con
      `crear_webservice_desde_procedure`) vía `modificar_webservice` (SSQL con los 2 parámetros
      nuevos) + `agregar_parametro_webservice` (`P_ORDEN_POR_AGENDA` Smallint,
      `P_FECHA_AGENDA` Date). Requirió que el desarrollador tomara el webservice (pertenecía a otro
      desarrollador). Releído en frío: `.md` confirma SSQL y DDL del procedure con la firma nueva.

## 3. Estructura del formulario (tools MCP)

- [x] 3.1 Crear el control de filtro nuevo "Fecha de agenda" con la tool MCP `crear_control`
      (`COD_TIPO_CONTROL` 18, mismo tipo que `filtro-fecha-desde`/`filtro-fecha-hasta` — design.md
      decisión 6), `ID: filtro-fecha-agenda`, dentro del contenedor `17042357`, junto a los otros
      filtros de fecha. Verificar completado: el control aparece en `obtener_estado_formulario` con
      el `ID` y `COD_PROCESO_SIST_CONTROL_PADRE` esperados.
      **Verificado tras compilar:** `COD_PROCESO_SISTEMA_CONTROL 170772553`, `ID filtro-fecha-agenda`,
      `COD_PROCESO_SIST_CONTROL_PADRE 17042357`, renderizado como `<input type="DATE" id="filtro-fecha-agenda">`
      en `form.html`.
- [x] 3.2 Agregar la columna nueva "AGENDA" a la grilla `GRID_MISTICKETS` con la tool MCP
      `agregar_columna_grilla` (`CAMPO: "AGENDA"`, `TITULO: "AGENDA"`, `COD_TIPO_CONTROL` 1 — mismo
      tipo que `ESTADO`/`PRIORIDAD`, ya que el contenido es HTML armado en JS — design.md decisión
      7). Verificar completado: la columna aparece en `obtener_estado_formulario` dentro de
      `GRID_MISTICKETS.COLUMNAS`.
      **Verificado tras compilar:** columna 12 de `GRID_MISTICKETS` (17042216) con
      `CAMPO: "AGENDA"`, `TITULO: "AGENDA"`, `COD_TIPO_CONTROL: 1`.
      **Ajuste post-verificación manual (8.1):** a pedido del desarrollador, se reposicionó AGENDA
      antes de ACCIONES (`modificar_columna_grilla` cambiando `POSICION`: AGENDA→9, BTN_ACCIONES→10,
      FECHA_ULTIMA_ACTUALIZACION→11, FECHA_CREACION→12). Recompilado y verificado en frío: el orden
      de `<th data-CAMPO>` en `form.html` es ahora `...ESTADO, AGENDA, BTN_ACCIONES...`.

## 4. JavaScript de eventos (edición directa de archivo existente)

- [x] 4.1 En `eventos/170421179-FORM_SCRIPTS.js`, reemplazar el `.html(...)` de
      `#CONTROL_FORM_1704278` (línea ~120) para que arme las 4 opciones con los values/labels de la
      tabla de design.md decisión 8. Verificar completado: al abrir el formulario, el select muestra
      las 4 opciones en ese orden y texto (spec: Opciones del select "Ordenar por").
      **Verificado tras compilar:** JS persistido con las 4 `<option>` en el orden y texto exactos.
- [x] 4.2 En la misma función `cargarTickets()`, reemplazar la línea que arma `P_ORDEN_DESC` (~153)
      por el mapeo de la tabla de design.md decisión 8, agregando `P_ORDEN_POR_AGENDA` al objeto
      `params`. Verificar completado: revisando `read_network_requests`/logs, cada opción del select
      envía el par `P_ORDEN_DESC`/`P_ORDEN_POR_AGENDA` correcto (spec: Orden del listado por fecha de
      creación / por última agenda).
      **Nota:** verificación de red (`read_network_requests`) queda para testing (grupo 7/8, no
      corrido todavía por indicación del desarrollador). El mapeo en código sigue exactamente la
      tabla de design.md decisión 8.
- [x] 4.3 Agregar `P_FECHA_AGENDA` al objeto `params` de `cargarTickets()`, leído de
      `filtrosActivos.fechaAgenda` (convertido a `YYYY-MM-DD` si el control de fecha lo entrega en
      otro formato — confirmar formato real de `COD_TIPO_CONTROL` 18 antes de escribir la
      conversión, siguiendo `jk3-javascript-conventions` para fechas sin hora). Verificar
      completado: seleccionar una fecha en el filtro y confirmar que `P_FECHA_AGENDA` viaja con el
      valor esperado.
      **Nota:** `COD_TIPO_CONTROL` 18 renderiza `<input type="DATE">` nativo (mismo que
      `filtro-fecha-desde`/`filtro-fecha-hasta`, que tampoco convierten su `.val()`), que entrega
      `YYYY-MM-DD` directo — sin conversión necesaria. Verificación funcional en vivo pendiente del
      testing (grupo 7/8).
- [x] 4.4 Extender `obtenerFiltrosDesdeURL()`, `actualizarURL`, y el listener de
      `filtro-fecha-agenda` (`change`, mismo patrón que `filtro-fecha-desde`/`filtro-fecha-hasta`)
      para persistir el filtro nuevo en la URL y en `filtrosActivos`. Verificar completado: recargar
      la página con `?fechaAgenda=YYYY-MM-DD` en la URL precompleta el filtro y aplica el resultado.
      **Nota:** verificación funcional en vivo pendiente del testing (grupo 7/8).
- [x] 4.5 Sumar `fechaAgenda` a `obtenerCantidadFiltrosActivos()` para que el badge de filtros
      activos lo cuente. Verificar completado: al completar el filtro, el contador de
      `#BTN_FILTROS` incrementa en 1.
      **Nota:** verificación funcional en vivo pendiente del testing (grupo 7/8).
- [x] 4.6 En el `resultados.forEach(...)` de `cargarTickets()`, armar `el.AGENDA` con el layout de
      ícono + 2 líneas (`AGENDA_EVENTO` arriba, `AGENDA_FECHA` formateada abajo) a partir de las
      columnas nuevas del webservice, dejando `el.AGENDA = '<span class="text-primary">SIN
      ASIGNAR</span>'` cuando `AGENDA_FECHA` es `null` (mismo patrón que
      `PRIORIDAD`/`RESPONSABLE`/`CLIENTE`/`TIPO_SISTEMA`, líneas ~186-189). Verificar completado: un
      ticket con agenda muestra el bloque completo, uno sin agenda muestra "SIN ASIGNAR" en azul
      (`text-primary`) sin error en consola (spec: Columna AGENDA en la grilla del listado).
      **Nota:** verificación visual en vivo pendiente (grupo 8, requiere confirmación explícita del
      desarrollador).

## 5. Limpieza de filtros (edición directa de archivo existente)

- [x] 5.1 En `eventos/170421179-BTN_LIMPIAR_CLICK.js`, agregar `'fechaAgenda'` a la lista de
      parámetros de URL que se borran (línea ~58) y limpiar el value de `#filtro-fecha-agenda` y
      `filtrosActivos.fechaAgenda`, siguiendo el mismo patrón que `fechaDesde`/`fechaHasta`.
      Verificar completado: tras usar "Limpiar filtros" con `fechaAgenda` seteado, el filtro y la
      URL quedan sin ese parámetro.
      **Nota:** verificación funcional en vivo pendiente del testing (grupo 7/8).

## 6. Compilación y verificación

- [x] 6.1 Ejecutar `compilar_y_previsualizar` para el formulario y esperar `exitoso: true`.
      Verificar completado: la respuesta de la tool confirma compilación exitosa.
      **Verificado:** `exitoso: true`, `compiladoExitosamente: true`.
- [x] 6.2 Con lectura fresca de `form.json`/`form.html`, confirmar que `filtro-fecha-agenda` y la
      columna `AGENDA` aparecen con las propiedades esperadas (spec completa de este change).
      **Verificado (lectura fresca vía PowerShell, no cacheada):** `form.html` renderiza
      `<input type="DATE" id="filtro-fecha-agenda">` y el `<th>` de columna `AGENDA` con
      `data-CAMPO="AGENDA"`, `data-ID="CONTROL_GRID_17042216_12"`.

## 7. Testing automatizado (Playwright)

- [x] 7.1 Actualizar/crear `playwright/specs/misTicketsInterno.spec.js` (o el spec ya existente del
      formulario, si lo hay) con casos: el select "Ordenar por" muestra las 4 opciones en el orden
      correcto; elegir cada opción dispara una recarga del listado; el filtro "Fecha de agenda"
      acota el listado; un ticket con agenda muestra la columna AGENDA con datos, uno sin agenda
      muestra "SIN ASIGNAR" en azul. Verificar completado: los specs corren en verde contra la
      instancia local.
      **Verificado:** `playwright/specs/misTicketsInterno.spec.js` creado (4 tests, instancia
      `CREAR`), cubriendo las 4 opciones del select, el mapeo `P_ORDEN_DESC`/`P_ORDEN_POR_AGENDA` por
      opción (capturando el POST real a `PROC_GET_TICKETS_ADMIN_PORTAL`), el filtro `P_FECHA_AGENDA`,
      y la columna AGENDA con/sin datos (mock de la respuesta del webservice). Corrida completa
      (`npm test -- specs/misTicketsInterno.spec.js`) tuvo timeouts intermitentes de navegación
      (`waitForURL`/`networkidle` contra la instancia `CREAR`) en un test distinto cada corrida —
      nunca una assertion del spec — consistente con flakiness del servidor de la instancia, no del
      test. Confirmado corriendo los 4 tests uno por uno (`-g`), cada uno en verde de forma aislada.

## 8. Verificación manual

- [x] 8.1 Confirmar visualmente con el desarrollador (captura o descripción) el layout de la columna
      AGENDA (ícono + 2 líneas, ancho mínimo) en al menos un ticket con agenda, y que un ticket sin
      agenda muestra "SIN ASIGNAR" en azul (`text-primary`), ya que es un aspecto visual/layout que
      Playwright no valida por sí solo con precisión de diseño.
      **Confirmado por el desarrollador:** layout correcto; único ajuste pedido fue reposicionar la
      columna AGENDA antes de ACCIONES (ver nota en 3.2), ya aplicado y recompilado.

## 9. Ajuste adicional post-verificación (fuera del alcance original de esta spec)

- [x] 9.1 A pedido del desarrollador tras la verificación manual: resaltar en color morado
      (`#7B4DCC`) el texto de la columna AGENDA cuando la última agenda del ticket es **hoy** y está
      asignada al **usuario logueado**. Requirió:
      - Nuevo script DDL `003-proc-get-tickets-admin-portal-agenda-cod-usuario.sql` (columna de
        salida `AGENDA_COD_USUARIO INTEGER`, resuelta vía `EVENTOS.COD_AGENDA →
        AGENDA_EVENTOS.COD_USUARIO`), confirmado y aplicado por el desarrollador, movido a
        `aplicados/` con prefijo `20260929-`.
      - `.md` de dependencia releído en frío tras compilar: refleja `AGENDA_COD_USUARIO INTEGER`.
      - JS (`eventos/170421179-FORM_SCRIPTS.js`): helper `esFechaHoy()` (compara fecha local, sin
        hora) y condición `agendaEsHoyYMia` (`AGENDA_FECHA` es hoy Y `AGENDA_COD_USUARIO ===
        _usuario.COD_USUARIO`) aplicando `style="color:#7B4DCC !important;"` al título y la fecha
        de la columna AGENDA.
      - Recompilado y verificado en frío (`compiladoExitosamente: true`, JS persistido con el color
        y la condición).
      **Nota:** esta capability no estaba en `specs/misTicketsInterno/listado-agenda-tickets/spec.md`
      original — quedó fuera del `openspec-sync-specs`/archivado de este change salvo que el
      desarrollador pida sincronizarla al spec.
- [x] 9.2 A pedido del desarrollador: renombrar el título de la columna `AGENDA` a `ULTIMA AGENDA`
      (`modificar_columna_grilla`, `CAMPO`/`ID` internos sin cambios). Recompilado y verificado en
      frío: `<th data-CAMPO="AGENDA" data-ID="CONTROL_GRID_17042216_12">ULTIMA AGENDA</th>`.
