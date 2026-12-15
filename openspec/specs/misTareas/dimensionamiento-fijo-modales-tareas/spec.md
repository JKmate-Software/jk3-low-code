# dimensionamiento-fijo-modales-tareas Specification

## Purpose

Define que `#modal-archivados` y `#modal-tareas-columna` de `abm/misTareas` mantengan un tamaño
(alto/ancho) fijo sin importar la cantidad de resultados mostrados, y que `#modal-archivados`
comparta el mismo estilo de scroll interno y wrap de la columna de nombre que ya tiene correctamente
resuelto `#modal-tareas-columna`.

## Requirements

### Requirement: Tamaño fijo de modal-archivados y modal-tareas-columna
`#modal-archivados` y `#modal-tareas-columna` SHALL mantener un tamaño (alto y ancho) fijo,
independiente de la cantidad de filas que muestren `GRID_ARCHIVADOS` / `GRID_TAREAS_COLUMNA` en un
momento dado.

#### Scenario: Tamaño estable al usar el select de orden en modal-archivados
- **WHEN** el usuario cambia el select "Ordenar por" (`CONTROL_FORM_170422489`) de
  `#modal-archivados`, repintando `GRID_ARCHIVADOS` con otro orden
- **THEN** el alto y el ancho de `#modal-archivados` permanecen iguales a los que tenía antes del
  cambio.

#### Scenario: Tamaño estable al buscar en modal-archivados
- **WHEN** el usuario escribe un término en el input "Buscar" de `#modal-archivados` que reduce la
  cantidad de filas visibles de `GRID_ARCHIVADOS` (incluyendo a cero filas)
- **THEN** el alto y el ancho de `#modal-archivados` no cambian respecto al estado sin filtrar.

#### Scenario: Tamaño estable al buscar en modal-tareas-columna
- **WHEN** el usuario escribe un término en el input "Buscar" de `#modal-tareas-columna` que reduce
  la cantidad de filas visibles de `GRID_TAREAS_COLUMNA`
- **THEN** el alto y el ancho de `#modal-tareas-columna` no cambian respecto al estado sin filtrar.

#### Scenario: Tamaño estable al reordenar modal-tareas-columna
- **WHEN** el usuario cambia el select "Ordenar por" de `#modal-tareas-columna`
- **THEN** el alto y el ancho de `#modal-tareas-columna` permanecen iguales a los que tenía antes del
  cambio.

### Requirement: Paridad de estilos entre modal-archivados y modal-tareas-columna
`#modal-archivados` SHALL usar el mismo scroll interno (contenido con scroll propio dentro del
modal, sin que el modal en sí crezca) y el mismo wrap con clases custom en la columna de nombre que
ya usa `#modal-tareas-columna`.

#### Scenario: Scroll interno en modal-archivados con muchas filas
- **WHEN** `GRID_ARCHIVADOS` muestra más filas de las que entran en el alto fijo de
  `#modal-archivados`
- **THEN** el scroll ocurre dentro del contenedor de la grilla, igual que ya ocurre en
  `#modal-tareas-columna`, sin que el modal cambie de tamaño ni aparezca un scroll de página
  completa.

#### Scenario: Wrap consistente en la columna de nombre
- **WHEN** una tarea archivada tiene un nombre lo bastante largo como para no entrar en una sola
  línea de la columna de nombre de `GRID_ARCHIVADOS`
- **THEN** el texto hace wrap usando las mismas clases custom que ya usa la columna de nombre de
  `GRID_TAREAS_COLUMNA`, en vez de desbordar o truncarse de otra forma.

### Requirement: Esquinas sin redondear y padding ajustado en las cabeceras de ambos modales
`#GRID_ARCHIVADOS` SHALL tener borde izquierdo/derecho propio sin esquinas redondeadas en la fila de
cabecera de DataTables, y la regla genérica compartida `.dataTables_wrapper.dt-bootstrap4 >
.row:first-child` (hoy usada por `GRID_ARCHIVADOS` y `GRID_TAREAS_COLUMNA`) SHALL dejar de aplicar
`border-radius`. El panel de búsqueda/orden (`CONTROL_FORM_170772640`) de `#modal-tareas-columna`
SHALL no tener padding interno.

#### Scenario: Cabecera de GRID_ARCHIVADOS sin esquinas redondeadas
- **WHEN** se muestra la cabecera de `GRID_ARCHIVADOS`
- **THEN** tiene borde izquierdo y derecho (`1px solid #ddd`) y `border-radius: 0`, sin heredar el
  redondeo de la regla genérica compartida.

#### Scenario: Cabecera de GRID_TAREAS_COLUMNA sin esquinas redondeadas
- **WHEN** se muestra la cabecera de `GRID_TAREAS_COLUMNA`
- **THEN** conserva el borde pero sin `border-radius`, ya que la regla genérica compartida deja de
  redondear esquinas.

#### Scenario: Panel de búsqueda de modal-tareas-columna sin padding
- **WHEN** se muestra `#modal-tareas-columna`
- **THEN** el panel `CONTROL_FORM_170772640` que contiene "Buscar"/"Ordenar por" no tiene padding
  interno.
