# dashboard_detallex_desarrollador/panel-tiempo-ui Specification

## Purpose

Define la presentación visual del panel "En que se fue el tiempo" del formulario
`dashboardDetallexDesarrollador`, que resume el desglose de horas por tipo de tarea del
desarrollador.

## Requirements

### Requirement: Ocultar div decorativo del panel
El panel "En que se fue el tiempo" SHALL mantener oculto el primer `div` con clase
`d-flex rounded-3 overflow-hidden mb-3` dentro del control `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO`, por
no aportar información relevante al usuario.

#### Scenario: Carga del panel
- **WHEN** se renderiza `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` del panel "En que se fue el tiempo"
- **THEN** el primer `div` con clase `d-flex rounded-3 overflow-hidden mb-3` no es visible en
  pantalla

### Requirement: Padding del contenedor del listado
El control `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` SHALL tener la clase CSS `p-3` aplicada, para que su
contenido tenga separación respecto al borde del panel.

#### Scenario: Clase de padding presente
- **WHEN** se inspecciona el markup de `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO`
- **THEN** el control tiene la clase `p-3` entre sus clases CSS

### Requirement: Dot indicador por tipo de tarea
Cada ítem `<li class="py-1">` del listado de tipos de tarea dentro de
`HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` SHALL mostrar un dot (punto) a la izquierda del nombre del tipo
de tarea, sin alterar el resto del contenido del ítem (por ejemplo, el valor/porcentaje de tiempo
asociado).

#### Scenario: Listado con múltiples tipos de tarea
- **WHEN** el panel "En que se fue el tiempo" lista los tipos de tarea (ej. Desarrollo, Soporte,
  Reuniones) en elementos `<li class="py-1">`
- **THEN** cada `<li>` muestra un dot a la izquierda seguido del nombre del tipo de tarea, y
  conserva el resto de su contenido original

#### Scenario: Listado vacío
- **WHEN** no hay tipos de tarea con tiempo registrado para mostrar
- **THEN** no se renderiza ningún `<li>` ni dot, y el resto del panel no se rompe
