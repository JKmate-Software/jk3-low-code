## MODIFIED Requirements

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
