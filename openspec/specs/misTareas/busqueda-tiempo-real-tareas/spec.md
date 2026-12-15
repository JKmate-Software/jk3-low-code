# busqueda-tiempo-real-tareas Specification

## Purpose

Permite al desarrollador encontrar rápidamente una tarea puntual dentro del tablero kanban de
`abm/misTareas` filtrando en tiempo real, sin depender de una consulta nueva al servidor.

## Requirements

### Requirement: Filtro en tiempo real sobre las tareas ya cargadas
El formulario `abm/misTareas` (`170421183-misTareas`) SHALL exponer un control INPUT TEXT con
clase `barraBusquedaKanban` (ID `barraBusquedaMisTareas`) que, en cada evento de tecleo, filtre
las tareas visibles en el tablero kanban usando únicamente los datos ya presentes en
`window.tareasMap`, sin invocar `WebserviceJKMT.Ejecutar` ni ninguna otra consulta al servidor.

**Nota de implementación:** no se usa la clase literal `barraBusqueda` (como pedía el proposal
original) porque `abm/misTareas` ya tiene otro input con esa clase dentro del modal "Archivados"
(`CONTROL_FORM_170422488`), y la función global `moverBusqueda()` (`Plantillas/Portal de
Tickets/plantilla.js`) engancha cualquier elemento `.barraBusqueda` al filtro real de
`GRID_ARCHIVADOS` (DataTables) -- efecto no deseado aquí. Decisión confirmada con el desarrollador
durante la implementación: usar `barraBusquedaKanban` como clase propia, con el mismo estilo visual
replicado en un `<style>` propio del formulario (control `CSS_AJUSTES_MISTAREAS` -- consolidado ahí
junto con otro ajuste de CSS no relacionado, para no duplicar el margen por defecto de 15px que cada
HTMLBOX "solo CSS" nuevo le suma a la altura de la página).

#### Scenario: Tipear en la barra de búsqueda filtra las tareas visibles
- **WHEN** el usuario tipea texto en el input `barraBusquedaMisTareas` de `abm/misTareas`
- **THEN** el tablero kanban muestra únicamente las tareas de `window.tareasMap` cuyo contenido
  visible coincide con el texto tipeado, sin ningún llamado nuevo a `WebserviceJKMT.Ejecutar`

#### Scenario: Vaciar la barra de búsqueda restaura el listado completo
- **WHEN** el usuario borra todo el texto del input `barraBusquedaMisTareas`
- **THEN** el tablero kanban vuelve a mostrar todas las tareas de `window.tareasMap` según la
  paginación/kanban normal del formulario

#### Scenario: Presionar Limpiar también vacía la barra de búsqueda
- **WHEN** el usuario presiona `BTN_LIMPIAR_FILTROS` estando `barraBusquedaMisTareas` con texto
  tipeado
- **THEN** `barraBusquedaMisTareas` queda vacío y el tablero kanban vuelve a mostrar todas las
  tareas de `window.tareasMap` según la paginación/kanban normal del formulario, además de limpiarse
  el resto de los filtros de `COLLAPSE_FILTROS` como ya ocurría antes de este change

### Requirement: Posición y estilo de la barra de búsqueda
El input `barraBusquedaMisTareas` de `abm/misTareas` SHALL quedar ubicado dentro del panel de
filtros (`COLLAPSE_FILTROS`), como el PRIMER campo del panel (antes de "contenedor badges" y de
cualquier otro filtro), con `RESPONSIVE: "col-12"` (ancho completo, a diferencia del resto de los
campos del panel que usan `col-md-4`), y SHALL reutilizar el mismo estilo visual que el input
`#barraBusqueda` de `abm/misTicketsInterno` (`170421179-misTicketsInterno`), aplicado mediante CSS
propio del formulario en vez de la clase compartida (ver nota de implementación arriba).

**Historial de la decisión de layout (no normativo, solo contexto):** se probaron dos variantes de
header principal (barra centrada sola entre título y botones; luego título+barra+botones
compartiendo una fila con los botones apilándose en mobile) y el desarrollador pidió revertir
ambas ("no me gusto nada... deja como estaba en el diseño original") -- el header principal del
formulario queda exactamente como estaba antes de este change (título → `BTN_FILTROS` →
`BTN_ARCHIVADOS` → `BTN_REFRESCAR_TAREAS` → `BTN_AGREGAR_TAREA` → descripción), y la barra de
búsqueda se reubicó dentro del panel de filtros en su lugar.

A diferencia del resto de los campos de `COLLAPSE_FILTROS` (que solo aplican al hacer click en
"Buscar"), la barra de búsqueda sigue filtrando en tiempo real en cliente, de forma independiente
-- no está conectada a `BTN_BUSCAR_FILTROS` ni al contador de filtros activos. Sí SHALL vaciarse
cuando el usuario presiona `BTN_LIMPIAR_FILTROS` (ver requirement "Filtro en tiempo real sobre las
tareas ya cargadas" más arriba).

#### Scenario: La barra de búsqueda aparece dentro del panel de filtros tras compilar
- **WHEN** se compila `abm/misTareas` con `compilar_y_previsualizar` y se revisa `form.html`
- **THEN** el control con clase `barraBusquedaKanban` aparece, en el DOM, como hijo de
  `COLLAPSE_FILTROS`, y el header principal del formulario (título, botones, descripción) no tiene
  ningún control nuevo agregado por este change
