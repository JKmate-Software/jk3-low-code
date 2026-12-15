# estado-vacio-grilla-notificaciones Specification

## Purpose

Define el mensaje y comportamiento de estado vacío que debe mostrar `GRID_NOTIFICACIONES` (formulario
`notificaciones`) cuando no trae registros, siguiendo el mismo patrón visual y de timing que
`mostrarMensajeVacio()` de la plantilla "Portal de Tickets".

## Requirements

### Requirement: Mensaje de estado vacío en GRID_NOTIFICACIONES
Cuando `GRID_NOTIFICACIONES` del formulario `notificaciones` no trae registros (cantidad de
resultados igual a 0), el formulario SHALL insertar, dentro del contenedor propio de
`GRID_NOTIFICACIONES` y después de su `.dataTables_scroll`, un bloque:

```html
<div class="mensaje-sin-resultados text-center text-muted py-3">
    <div class="icon-inbox fs-1"></div>
    No se encontraron notificaciones.
</div>
```

El selector usado para ubicar el contenedor y para remover cualquier `.mensaje-sin-resultados`
previo antes de reevaluar SHALL estar acotado al contenedor de `GRID_NOTIFICACIONES` puntual
(nunca un selector global tipo `$(".dataTables_scroll")` sin acotar), para no afectar otras
grillas que puedan coexistir en la misma página.

El bloque `.mensaje-sin-resultados` SHALL mostrarse con sus 4 esquinas redondeadas, consistentes
con el radio de borde del resto del panel de `GRID_NOTIFICACIONES` -- en particular, su esquina
superior SHALL quedar redondeada igual que las otras 3, sin ningún borde recto visible arriba del
bloque.

#### Scenario: Grilla sin notificaciones al cargar el formulario
- **WHEN** se abre el formulario `notificaciones` y `PROC_LIST_NOTIF_MSJ_TICKET` no devuelve
  ningún registro para el usuario/cliente actual
- **THEN** `GRID_NOTIFICACIONES` muestra el bloque `.mensaje-sin-resultados` con el ícono y el
  texto "No se encontraron notificaciones.", centrado y atenuado, debajo de la grilla, con sus 4
  esquinas redondeadas (incluida la superior) consistentes con el resto del panel

#### Scenario: Timing cuando el wrapper de la grilla ya existe en el DOM
- **WHEN** se evalúa el estado vacío y `.dataTables_scroll` de `GRID_NOTIFICACIONES` ya está
  presente en el DOM
- **THEN** el bloque de mensaje se pinta de inmediato, sin esperar ningún evento adicional

#### Scenario: Timing cuando el wrapper de la grilla todavía no existe
- **WHEN** se evalúa el estado vacío y `.dataTables_scroll` de `GRID_NOTIFICACIONES` todavía no
  está presente en el DOM
- **THEN** el formulario espera el evento `draw.dt` acotado a `GRID_NOTIFICACIONES` (vía
  `$grid.one("draw.dt", ...)`) antes de insertar el bloque de mensaje

#### Scenario: Filtro "No leídas" sin resultados
- **WHEN** el usuario filtra `GRID_NOTIFICACIONES` por "No leídas" y no hay notificaciones no
  leídas pendientes
- **THEN** el bloque `.mensaje-sin-resultados` se muestra con sus 4 esquinas redondeadas, sin
  ningún borde recto visible arriba del bloque

### Requirement: Sin mensaje de estado vacío cuando hay notificaciones
Cuando `GRID_NOTIFICACIONES` trae uno o más registros, el formulario SHALL comportarse igual que
antes de este cambio: no debe insertarse ningún bloque `.mensaje-sin-resultados`, y cualquier
bloque de ese tipo insertado por una carga anterior SHALL ser removido antes de pintar los
registros nuevos.

#### Scenario: Grilla con notificaciones cargadas
- **WHEN** se abre o recarga el formulario `notificaciones` y `PROC_LIST_NOTIF_MSJ_TICKET` devuelve
  al menos un registro
- **THEN** `GRID_NOTIFICACIONES` muestra las filas de notificaciones normalmente y no hay ningún
  bloque `.mensaje-sin-resultados` visible dentro de su contenedor

### Requirement: Aislamiento frente a otras grillas en la misma página
Cuando el formulario `notificaciones` (o cualquier formulario que reutilice este patrón) tiene más
de una grilla en la misma página, el mensaje de estado vacío de `GRID_NOTIFICACIONES` SHALL
aparecer únicamente debajo de `GRID_NOTIFICACIONES`, sin afectar ni duplicarse en otras grillas.

#### Scenario: Página con GRID_NOTIFICACIONES y otra grilla, ambas sin registros
- **WHEN** la página tiene `GRID_NOTIFICACIONES` y otra grilla distinta, y ambas no traen
  registros
- **THEN** cada grilla muestra su propio bloque `.mensaje-sin-resultados` de forma independiente,
  sin que el selector de una grilla elimine o duplique el mensaje de la otra
