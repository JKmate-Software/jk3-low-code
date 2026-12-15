# busqueda-orden-modal-tareas-columna Specification

## Purpose

Define el buscador y el orden client-side de `#modal-tareas-columna` (`GRID_TAREAS_COLUMNA`) en
`abm/misTareas`, replicando el patrón visual de `#modal-archivados` sin depender de ningún
webservice, y elimina el CSS que forzaba el buscador nativo de DataTables a la izquierda.

## Requirements

### Requirement: Controles de búsqueda y orden en modal-tareas-columna
`#modal-tareas-columna` SHALL mostrar, arriba de `GRID_TAREAS_COLUMNA`, un input de texto "Buscar"
y un select "Ordenar por" con las opciones "Mas recientes" (valor `1`) y "Mas antiguos" (valor `2`),
con el mismo estilo visual (layout, clases Bootstrap) que `CONTROL_FORM_170422488` /
`CONTROL_FORM_170422489` de `#modal-archivados`.

#### Scenario: Apertura inicial del modal
- **WHEN** el usuario abre `#modal-tareas-columna` desde `.btn-ver-columna` (`abrirModalTareasColumna`)
- **THEN** la grilla `GRID_TAREAS_COLUMNA` se muestra con el select "Ordenar por" en su valor inicial
  "Mas recientes" (`1`) y el input "Buscar" vacío, sin alterar el orden con el que ya se arma el
  array `tareas` en `abrirModalTareasColumna()`.

### Requirement: Orden client-side sin llamada a webservice
El select "Ordenar por" de `#modal-tareas-columna` SHALL reordenar, exclusivamente en el cliente,
las filas ya calculadas por `abrirModalTareasColumna()` para la columna abierta (combinación de
tarjetas activas del DOM + pendientes de paginación), sin invocar `WebserviceJKMT.Ejecutar` ni
ningún otro webservice. Con "Mas recientes" (`1`) SHALL conservarse el orden ya usado por la
columna del tablero (el mismo con el que hoy se arma `tareas` en `abrirModalTareasColumna`); con
"Mas antiguos" (`2`) SHALL invertirse ese orden.

#### Scenario: Cambiar a "Mas antiguos"
- **WHEN** el usuario, con `#modal-tareas-columna` abierto, selecciona "Mas antiguos" en
  `CONTROL_FORM` del select "Ordenar por"
- **THEN** `GRID_TAREAS_COLUMNA` se repinta mostrando primero la tarea que hoy aparece última en el
  orden de la columna, sin ninguna llamada de red.

#### Scenario: Volver a "Mas recientes"
- **WHEN** el usuario vuelve a seleccionar "Mas recientes" luego de haber elegido "Mas antiguos"
- **THEN** `GRID_TAREAS_COLUMNA` recupera el orden original con el que `abrirModalTareasColumna()`
  armó el array `tareas` para esa columna.

### Requirement: Búsqueda client-side en modal-tareas-columna
El input "Buscar" de `#modal-tareas-columna` SHALL filtrar, exclusivamente en el cliente, las
filas ya calculadas por `abrirModalTareasColumna()` para la columna abierta, sin invocar ningún
webservice ni depender del buscador nativo de DataTables (`dataTables_filter`) sobre
`GRID_TAREAS_COLUMNA`.

#### Scenario: Filtrar por texto
- **WHEN** el usuario escribe un término en el input "Buscar" de `#modal-tareas-columna`
- **THEN** `GRID_TAREAS_COLUMNA` muestra únicamente las filas cuyos campos visibles coinciden con
  el término, respetando el orden vigente ("Mas recientes" o "Mas antiguos").

#### Scenario: Vaciar el buscador
- **WHEN** el usuario borra el contenido del input "Buscar"
- **THEN** `GRID_TAREAS_COLUMNA` vuelve a mostrar todas las filas de la columna, en el orden vigente.

### Requirement: Orden por defecto de DataTables en modal-tareas-columna
El `form.html` de `abm/misTareas` SHALL dejar de incluir las reglas CSS que invertían el orden por
defecto de `dataTables_wrapper` para `GRID_TAREAS_COLUMNA` (reglas de la tarea JKmate #6614 sobre
`#GRID_TAREAS_COLUMNA .dataTables_wrapper > .row:first-child > div:first-child` y `div:last-child`),
de modo que el buscador nativo de DataTables (si queda visible) y el selector de cantidad de
registros respeten el orden por defecto de la librería.

#### Scenario: Orden del wrapper de DataTables tras el cambio
- **WHEN** se inspecciona `#GRID_TAREAS_COLUMNA .dataTables_wrapper > .row:first-child` en
  `form.html` tras compilar
- **THEN** no existe ninguna regla CSS que fije `order: 1`/`order: 2` sobre sus hijos, a diferencia
  del estado anterior al cambio.

### Requirement: modal-archivados no se modifica
El mecanismo de orden de `#modal-archivados` (select `CONTROL_FORM_170422489` reconsultando
`GET_ASIGNACION_DESARROLLADORES` con `IN_ORDEN_DESC`) SHALL permanecer sin cambios tras este change.
El input de búsqueda (`CONTROL_FORM_170422488`), el tamaño del modal y su estilo visual quedan fuera
del alcance de este requisito: ver `misTareas/busqueda-modal-archivados` y
`misTareas/dimensionamiento-fijo-modales-tareas`.

#### Scenario: modal-archivados sigue ordenando por fecha
- **WHEN** el usuario cambia el select "Ordenar por" de `#modal-archivados`
- **THEN** `GRID_ARCHIVADOS` se recarga vía `recargarTareas()` con `IN_ORDEN_DESC`, exactamente
  igual que antes de este change.

### Requirement: Ocultar buscador nativo de DataTables en modal-tareas-columna
`#modal-tareas-columna` SHALL ocultar la barra de búsqueda nativa de DataTables (`dataTables_filter`)
de `GRID_TAREAS_COLUMNA`, dado que el filtrado real ya lo resuelve el input custom "Buscar"
existente y la barra nativa no tiene ningún efecto sobre los resultados.

#### Scenario: Barra nativa no visible
- **WHEN** el usuario abre `#modal-tareas-columna`
- **THEN** no se ve ningún `dataTables_filter` nativo de `GRID_TAREAS_COLUMNA`; solo es visible el
  input custom "Buscar" ya existente.

#### Scenario: Búsqueda custom sigue funcionando
- **WHEN** el usuario escribe un término en el input custom "Buscar" de `#modal-tareas-columna`
  tras ocultarse la barra nativa
- **THEN** `GRID_TAREAS_COLUMNA` filtra exactamente igual que antes de ocultar la barra nativa.
