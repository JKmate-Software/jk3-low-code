## 1. Verificación previa

- [x] 1.1 Revisar `form.html`/`form.json` de `abm/misTareas` (170421183) para confirmar si la clase
      `badge-activo` (o equivalente) ya está disponible en sus estilos propios, o si solo existe en
      `Plantillas/Portal de Tickets/plantilla.js` de `abm/misTickets` — verificado leyendo ambos
      formularios, sin asumir.

## 2. Implementación

- [x] 2.1 Si `badge-activo` no está disponible en los estilos de `abm/misTareas`, agregar la clase
      necesaria usando la tool MCP `modificar_control` (nunca editando `form.html` a mano), y correr
      `compilar_y_previsualizar` verificando `exitoso: true`, seguido de una lectura fresca de
      `form.html` buscando la clase agregada.
- [x] 2.2 Agregar la función `actualizarBadgesFiltroDesarrollador(codFiltro)` en el bloque `SCRIPT`
      de `abm/misTareas`, implementando con jQuery los tres casos: `codFiltro === codDesarrollador`
      (activa `CONTROL_FORM_17042398`, desactiva `CONTROL_FORM_17042400`), `codFiltro === undefined`
      (activa `CONTROL_FORM_17042400`, desactiva `CONTROL_FORM_17042398`), y cualquier otro valor
      (desactiva ambos) — verificado leyendo el archivo de eventos tras guardar.
- [x] 2.3 Editar los handlers de click de los badges en `170421183-FORM_ONLOAD.js` (líneas 144-160)
      para invocar `actualizarBadgesFiltroDesarrollador` con el valor de `codDesarrolladorFiltro` ya
      calculado por cada handler, sin duplicar la comparación — verificado clickeando "Mis tareas" y
      "Todo el equipo" y confirmando el cambio de clase en cada uno.
- [x] 2.4 Editar `170421183-170422529-BTN_BUSCAR_FILTROS_CLICK.js` para invocar
      `actualizarBadgesFiltroDesarrollador` con el `codDesarrolladorFiltro` resultante después de
      aplicar el filtro por el select "Desarrollador" (`CONTROL_FORM_17042370`) — verificado
      aplicando el filtro con el propio desarrollador, vacío, y un desarrollador distinto.
- [x] 2.5 Editar el bloque de restauración de filtros desde URL en `170421183-FORM_ONLOAD.js`
      (líneas 118-140) para invocar `actualizarBadgesFiltroDesarrollador` con el
      `codDesarrolladorFiltro` restaurado, reflejando el estado correcto sin interacción del usuario
      — verificado recargando la página con un filtro de desarrollador persistido en la URL.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar `playwright/specs/misTareas.spec.js` agregando casos para: click en "Mis
      tareas" activa ese badge y desactiva "Todo el equipo"; click en "Todo el equipo" activa ese
      badge y desactiva "Mis tareas"; aplicar filtro con "Buscar" seleccionando el propio
      desarrollador activa "Mis tareas"; aplicar filtro con "Buscar" sin desarrollador seleccionado
      activa "Todo el equipo"; aplicar filtro con "Buscar" con un desarrollador distinto no deja
      ningún badge activo; recargar con un filtro de desarrollador persistido en la URL refleja el
      badge correspondiente sin interacción — verificado corriendo la suite completa del spec.

## 4. Testing con Claude in Chrome

- [x] 4.1 Ejercitar manualmente contra la instancia local los seis casos del punto 3.1 antes de
      fijarlos en el spec de Playwright, dejando confirmación explícita del desarrollador de que el
      estado visual observado coincide con lo esperado.
