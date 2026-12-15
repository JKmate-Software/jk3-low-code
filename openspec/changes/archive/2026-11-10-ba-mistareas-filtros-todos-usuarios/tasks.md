## 1. `FORM_SCRIPTS.js` — gate único y limpieza acotada de URL

- [x] 1.1 Declarar `const esAdmin = _usuario.ES_ADMIN === 1;` junto al resto de las constantes de
  cabecera (`codUsuario`, `codDesarrollador`), y verificar que queda disponible para
  `FORM_ONLOAD.js` (mismo patrón ya usado por `filtroTareasURL`/`hayFiltrosTareasEnURL`).
- [x] 1.2 Agregar la función `limpiarFiltroDesarrolladorDeURL()` que elimina únicamente los
  parámetros `desarrollador` y `desarrolladorNombre` de la URL (no usar `PARAMS_FILTRO_TAREAS`
  completo), y verificar con un `console.log` temporal (o inspección del DOM/URL en el navegador)
  que `limpiarFiltrosTareasDeURL()` sigue intacta y sin nuevas referencias.
- [x] 1.3 Reemplazar el bloque `if (_usuario.ES_ADMIN !== 1 && hayFiltrosTareasEnURL) {
  limpiarFiltrosTareasDeURL(); }` (líneas ~81-83) por `if (!esAdmin && hayFiltrosTareasEnURL) {
  limpiarFiltroDesarrolladorDeURL(); }`, comentando el bloque reemplazado con fecha + desarrollador
  en vez de borrarlo, y verificar que el comentario explicativo de las líneas 77-80 se actualiza
  para reflejar el nuevo criterio (ya no "los filtros del panel son exclusivos de administradores").
- [x] 1.4 Actualizar el bloque de restauración de variables de filtro (líneas ~85-97) para que
  `codDesarrolladorFiltro` se asigne desde `filtroTareasURL.codDesarrollador` solo si `esAdmin`, y
  al valor propio (`codDesarrollador`) en caso contrario — sin condicionar el resto de las
  variables (`codDesarrolladorRespFiltro`, `prioridadFiltro`, `estadoAsignacionFiltro`,
  `codTipoAsignacionFiltro`, `codEmpresaFiltro`, `codAsignacionFiltro`, `fechaDesdeFiltro`,
  `fechaHastaFiltro`) a `esAdmin` — y verificar releyendo el archivo que la condición
  `hayFiltrosTareasEnURL` ya no depende de `ES_ADMIN`/`esAdmin` para esas variables.

## 2. `FORM_ONLOAD.js` — separar visibilidad de `BTN_FILTROS` y del selector de desarrollador

- [x] 2.1 Reemplazar el bloque de líneas ~108-116 (`if (_usuario.ES_ADMIN !== 1) { ... }`) por dos
  bloques independientes bajo `if (!esAdmin) { ... }`: uno que oculte únicamente
  `CONTROL_FORM_17042370` (confirmar en `form.json`/`form.html` compilado el selector real a
  ocultar — el control en sí o su `.parent()` si está envuelto con label) y otro que preserve el
  CSS de ocultamiento de la columna "Desarrollador" en `GRID_ARCHIVADOS`, comentando el bloque
  original con fecha + desarrollador. Verificar que `BTN_FILTROS` ya no aparece en ninguna
  condición de `ES_ADMIN`/`esAdmin` en todo el archivo.
- [x] 2.2 Quitar la línea `$('#BTN_ARCHIVADOS').parent().addClass('ms-auto');` del bloque anterior
  (ya no depende de la ausencia de `BTN_FILTROS`), y verificar visualmente tras compilar (tarea 3)
  que la barra superior sigue alineada correctamente para un usuario no-admin.
- [x] 2.3 Cambiar la condición del bloque de restauración/expansión de `COLLAPSE_FILTROS` (líneas
  ~118-140) de `_usuario.ES_ADMIN === 1 && hayFiltrosTareasEnURL` a `hayFiltrosTareasEnURL` a
  secas, y dentro de ese bloque condicionar a `esAdmin` únicamente las dos líneas que restauran
  `CONTROL_FORM_17042370`/`CONTROL_FORM_17042370_JKSEARCH` desde `filtroTareasURL` (en el `else` de
  esa condición puntual, fijar el valor al propio `codDesarrollador`/`_usuario.ALIAS`, igual que ya
  hace hoy la rama `else` general). Verificar releyendo el archivo que el resto de las líneas de
  restauración (Desarrollador responsable, Prioridad, Estado, Tipo, Empresa, Código de tarea,
  fechas) quedan fuera de cualquier condición de `esAdmin`.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `170421183-misTareas` y confirmar
  `exitoso: true` antes de continuar.
- [x] 3.2 Releer en frío `eventos/170421183-FORM_ONLOAD.js` y `eventos/170421183-FORM_SCRIPTS.js`
  (no reusar la copia en memoria) y confirmar que los bloques quedaron como se describe en las
  tareas 1 y 2, sin gates duplicados de `ES_ADMIN` fuera de `esAdmin`.
- [x] 3.3 Comparar visualmente la barra superior y el panel de filtros con un usuario admin y uno
  no-admin, confirmando que `BTN_FILTROS` se ve en ambos casos y que el selector "Desarrollador"
  solo aparece para el admin. Verificado en vivo contra la instancia real durante esta sesión
  (no con `capturar_vista_previa_formulario`), junto con los hallazgos del grupo 5.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 Actualizar o crear `playwright/specs/misTareas.spec.js` con un caso para un usuario
  no-admin: abre el formulario, verifica que `BTN_FILTROS` es visible, abre el panel y verifica que
  `CONTROL_FORM_17042370` NO está presente/visible, carga un valor en Prioridad (u otro filtro no
  exclusivo) y confirma que el tablero se recarga filtrado.
- [ ] 4.2 Agregar un caso para un usuario admin que confirme que `CONTROL_FORM_17042370` sigue
  visible y funcional (selección de otro desarrollador + "Buscar" sigue trayendo sus tareas), sin
  regresión respecto al comportamiento previo.
- [ ] 4.3 Agregar un caso que abra el formulario con un parámetro de URL no exclusivo (ej.
  `?prioridad=...`) como usuario no-admin y verifique que el panel se expande con el filtro
  aplicado, y otro caso que abra con `?desarrollador=...` como no-admin y verifique que ese
  parámetro se ignora (el tablero sigue mostrando solo las tareas propias).

  **Nota:** 4.1-4.3 quedan sin implementar a pedido explícito del desarrollador ("No tocar
  Playwright ahora") -- pendiente para otra sesión, no es un olvido.

### Testing con Claude in Chrome

- [x] 4.4 Ejercitar manualmente, contra la instancia de desarrollo, el flujo de un usuario no-admin
  abriendo el panel de filtros y buscando por Código de tarea, para confirmar en vivo que no
  depende de ningún dato que solo exista en el entorno de Playwright. Cubierto por la verificación
  en vivo de esta sesión (navegación real contra `telemedicina.jakemate.net:19090`).

### Verificación manual

- [x] 4.5 Pedir al desarrollador que confirme visualmente (captura o descripción) que la alineación
  de `BTN_ARCHIVADOS`/`BTN_FILTROS` en la barra superior se ve correcta para un usuario no-admin
  tras quitar `ms-auto` (Decisión 3/tarea 2.2), caso no cubierto por Playwright. Confirmado
  explícitamente por el desarrollador (2026-10-01).

## 5. Hallazgos adicionales detectados en vivo (no estaban en el proposal/spec originales)

- [x] 5.1 Corregir colisión de nombre: renombrar `esAdmin` → `esAdminMisTareas` en
  `FORM_SCRIPTS.js`/`FORM_ONLOAD.js` (colisionaba con `const esAdmin` de
  `Plantillas/Portal de Tickets/plantilla.js`, rompía la carga de la página entera).
- [x] 5.2 Ocultar `CONTROL_FORM_17042369` ("Desarrollador responsable") para no-admin
  (`FORM_ONLOAD.js`), y excluir `desarrolladorResp`/`desarrolladorRespNombre` de la
  restauración/limpieza de URL para no-admin (`FORM_SCRIPTS.js`).
- [x] 5.3 Ocultar los badges "Mis tareas"/"Todo el equipo" (`CONTROL_FORM_17042398`/`17042400`)
  para no-admin (`FORM_ONLOAD.js`) -- "Todo el equipo" bypasseaba la restricción del select
  Desarrollador.
- [x] 5.4 `BTN_LIMPIAR_FILTROS_CLICK.js`: forzar el filtro de desarrollador al propio usuario (no
  vaciarlo) para no-admin, y sumar la llamada a `actualizarBadgesFiltroDesarrollador()` que faltaba
  (afecta también a admin: el badge "Todo el equipo" ahora se activa al limpiar).
- [x] 5.5 Excluir `codDesarrolladorFiltro` del contador de filtros activos para no-admin
  (`obtenerCantidadFiltrosActivosTareas()` en `FORM_SCRIPTS.js`).
- [x] 5.6 `actualizarURLDesdeFiltrosTareas()`: nunca escribir `desarrollador`/`desarrolladorNombre`/
  `desarrolladorResp`/`desarrolladorRespNombre` en la URL para no-admin, ni con el valor forzado al
  propio usuario.
- [x] 5.7 (Bundle, sin relación con admin-exclusividad) `CONTENEDOR_BOTONES_FILTRO` (170422531) a
  `RESPONSIVE: "col-12"` vía `modificar_control`, y `CONTROL_FORM_17042371` ("Estado") oculto para
  todos los usuarios por no tener utilidad actual.
