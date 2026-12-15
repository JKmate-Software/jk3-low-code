# dashboardDocumentacionProcesos/paginado-integrado-grillas Specification

## Purpose

Define el comportamiento visual del paginado de DataTables cuando una grilla lo integra al mismo
contenedor que su cuerpo de datos, en vez de quedar como un bloque suelto debajo.

## Requirements

### Requirement: Clase reutilizable de paginado integrado
La plantilla "Portal de Tickets" SHALL exponer una clase CSS reutilizable, aplicable junto con
`tabla-sin-bordes`, que integre visualmente el row de paginado de DataTables
(`.dataTables_wrapper.dt-bootstrap4 > .row:nth-child(3)`) al contenedor de la grilla: borde de
`1px solid #ddd`, sin borde superior, y esquinas inferiores redondeadas (`0.5rem`).

#### Scenario: Grilla con la clase nueva muestra el paginado integrado
- **WHEN** un control de grilla tiene aplicada la clase nueva junto con `tabla-sin-bordes`
- **THEN** el row de paginado de DataTables se muestra con borde (sin borde superior) y ambas
  esquinas inferiores redondeadas, formando una sola pieza visual con el cuerpo de la grilla

### Requirement: Fondo y redondeo puntual de los divs internos del paginado
Dentro del row de paginado, el div de información de registros (primer div) SHALL mostrar fondo
blanco y esquina inferior izquierda redondeada (`0 0 0 0.5rem`); el div de controles de paginado
(segundo div) SHALL mostrar fondo blanco y esquina inferior derecha redondeada (`0 0 0.5rem 0`).

#### Scenario: Divs internos del paginado con fondo y esquinas propias
- **WHEN** una grilla tiene aplicada la clase nueva
- **THEN** el div izquierdo del row de paginado tiene fondo blanco y esquina inferior izquierda
  redondeada, y el div derecho tiene fondo blanco y esquina inferior derecha redondeada

### Requirement: Sin redondeo duplicado en la última fila de datos
Cuando una grilla tiene aplicadas simultáneamente `tabla-sin-bordes` y la nueva clase, el
`border-radius: 0 0 0.5rem 0` de `.tabla-sin-bordes .dataTables_scrollBody` SHALL quedar neutralizado,
de modo que la última fila de datos no muestre esquina redondeada propia. Las grillas que usan
únicamente `tabla-sin-bordes` (sin la clase nueva) SHALL conservar el redondeo actual de
`.dataTables_scrollBody` sin cambios.

#### Scenario: Grilla con ambas clases no duplica el redondeo
- **WHEN** una grilla tiene aplicadas `tabla-sin-bordes` y la clase nueva
- **THEN** la última fila de datos (`.dataTables_scrollBody`) no muestra esquina redondeada propia,
  y el único redondeo visible en la parte inferior es el del row de paginado

#### Scenario: Grilla con solo tabla-sin-bordes no cambia
- **WHEN** una grilla tiene aplicada únicamente la clase `tabla-sin-bordes`, sin la clase nueva
- **THEN** `.dataTables_scrollBody` conserva su `border-radius: 0 0 0.5rem 0` actual sin cambios

### Requirement: Aplicación en GRID_PRIORIDAD_DOC_PROC y GRID_CONSULTAR_DOC_PROC
Los controles `GRID_PRIORIDAD_DOC_PROC` y `GRID_CONSULTAR_DOC_PROC` del formulario
`abm/dashboardDocumentacionProcesos` SHALL tener la clase nueva aplicada además de
`tabla-sin-bordes` (sin reemplazarla), de modo que el paginado de ambas grillas se muestre
integrado al contenedor.

#### Scenario: Grillas del dashboard de documentación de procesos con paginado integrado
- **WHEN** se visualiza el formulario `abm/dashboardDocumentacionProcesos`
- **THEN** tanto `GRID_PRIORIDAD_DOC_PROC` como `GRID_CONSULTAR_DOC_PROC` muestran su paginado
  integrado al contenedor de la grilla, sin esquina redondeada duplicada en la última fila de datos
