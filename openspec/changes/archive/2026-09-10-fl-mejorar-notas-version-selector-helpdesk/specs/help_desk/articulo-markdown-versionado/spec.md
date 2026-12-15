## MODIFIED Requirements

### Requirement: Selector de versión del artículo
El sistema SHALL mostrar un selector de versión (`#versionSelector`) en `#articuloView` cuando
`HD_GET_VERSIONES_xART(I_SLUG, I_AUDIENCIA)` devuelve más de una fila, y SHALL ocultarlo por
completo cuando devuelve una sola fila. Cada opción del selector SHALL mostrar al menos el número de
versión y la fecha, y la nota de versión (`NOTAS_VERSION`) cuando esté presente.

Además, el sistema SHALL mostrar, en un recuadro informativo separado (`#versionNotaWrapper`, con
ícono, visualmente distinguible del resto del contenido — mismo patrón visual que el callout de
advertencia ya usado en el contenido del artículo) debajo de `#versionSelectorWrapper`, la
`NOTAS_VERSION` completa de la versión actualmente seleccionada, sin truncarla ni depender del wrap
de un `<option>`. Ese recuadro SHALL actualizarse cada vez que cambia la versión seleccionada
(incluida la carga inicial del artículo) y SHALL ocultarse por completo cuando la versión
seleccionada no tiene `NOTAS_VERSION`.

#### Scenario: Artículo con una sola versión
- **WHEN** se abre un artículo cuyo `HD_GET_VERSIONES_xART` devuelve exactamente una fila
- **THEN** `#versionSelector` no se muestra en la página

#### Scenario: Artículo con múltiples versiones
- **WHEN** se abre un artículo cuyo `HD_GET_VERSIONES_xART` devuelve más de una fila
- **THEN** `#versionSelector` se muestra con una opción por cada versión devuelta, incluyendo número
  de versión, fecha y `NOTAS_VERSION` si no es null

#### Scenario: Versión seleccionada con nota de versión
- **WHEN** la versión actualmente seleccionada en `#versionSelector` tiene `NOTAS_VERSION` no nula
- **THEN** `#versionNotaWrapper` se muestra como recuadro informativo con ícono y contiene el texto
  completo de esa `NOTAS_VERSION`, legible sin truncarse sin importar su longitud

#### Scenario: Versión seleccionada sin nota de versión
- **WHEN** la versión actualmente seleccionada en `#versionSelector` tiene `NOTAS_VERSION` nula
- **THEN** `#versionNotaWrapper` no se muestra (queda oculto, sin placeholder ni área vacía visible)

#### Scenario: Cambio de versión desde el selector
- **WHEN** el usuario elige una versión distinta en `#versionSelector`
- **THEN** `#versionNotaWrapper` se actualiza para reflejar la `NOTAS_VERSION` (o la ausencia de
  ella) de la nueva versión seleccionada
