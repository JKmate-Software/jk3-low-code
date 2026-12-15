**Tarea JKmate:** #6727 -- misTareas: etiquetas personales por usuario (boton, modal, 3 WS + CSS texto)

## Why

Hoy `abm/misTareas` no ofrece ninguna forma de que cada desarrollador organice sus propias tareas con
una categorización personal; solo existen los campos ya estructurados del tablero (estado, prioridad,
desarrollador). Se pide agregar etiquetas personales por usuario (no compartidas) para que cada
desarrollador pueda marcar sus tareas con texto libre y un color opcional tomado de la paleta ya
centralizada de badges.

## What Changes

- Nuevo botón "Etiquetas" en la barra superior de `abm/misTareas`, junto a los botones existentes
  (filtros, refrescar).
- Nuevo modal "Etiquetas" con: input de nombre obligatorio (validación client-side vía `BSNotify`, sin
  llamar al webservice si está vacío), selector de color con un círculo por cada clase `badge-*` ya
  existente (7 colores: crítica, ámbar, azul, amarillo, rojo, verde, morado — ninguno preseleccionado
  por defecto), botón "Crear etiqueta", y listado de las etiquetas del usuario actual como badges con
  botón "x" de eliminación inline (sin recargar el formulario).
- 3 webservices nuevos sobre un stored procedure cada uno, todos filtrados por `COD_USUARIO` de sesión:
  listar etiquetas propias, crear etiqueta (nombre + color opcional), eliminar etiqueta propia.
- Persistencia nueva: tabla dedicada para etiquetas por usuario (a definir su naming final en
  `design.md` siguiendo `firebird-conventions`), creada vía script en
  `db-scripts/misTareas/pendientes/` — no se ejecuta DDL directo.
- Nuevas clases utilitarias `.texto-critica`, `.texto-ambar`, `.texto-azul`, `.texto-amarillo`,
  `.texto-rojo`, `.texto-verde`, `.texto-morado` en `plantilla.css` de la Plantilla "Portal de Tickets",
  cada una con el mismo color de fondo que su `.badge-*` correspondiente, aplicado como color de texto
  plano.

## Capabilities

### New Capabilities
- `misTareas/etiquetas-personales-usuario`: ABM completo (alta/listado/baja) de etiquetas personales
  por usuario en `abm/misTareas`: botón, modal, validación de nombre obligatorio, selector de color
  restringido a los 7 `badge-*` existentes, y persistencia aislada por `COD_USUARIO`.

### Modified Capabilities
(ninguna — no se modifica el comportamiento observable de ninguna capability ya existente; las clases
`.texto-*` son una adición de utilidad en la plantilla compartida, no un cambio de requirement sobre
`shared/centralizacion-estilos-badges-stat-cards`, que regula exclusivamente el mecanismo `badge()`/
`statCard()`)

## Impact

- **Formulario**: `JK3-ADA/Forms/170421183-misTareas/` (control nuevo "Etiquetas" en barra superior,
  modal nuevo, eventos nuevos de alta/listado/baja de etiquetas).
- **Plantilla**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (7 clases `.texto-*` nuevas;
  verificar si ya está tomada en el checkout de esta instancia antes de tocarla).
- **Tools MCP**: `crear_control` (botón + modal + controles internos), `crear_evento_control` (alta,
  listado, baja, validación de nombre), `crear_webservice_desde_procedure` + `linkear_webservice_formulario`
  (los 3 webservices nuevos).
- **Cambios de BD**: tabla nueva para etiquetas por usuario + 3 stored procedures (listar/crear/eliminar).
  Ningún DDL se ejecuta directo: el script va a `db-scripts/misTareas/pendientes/<nombre>.sql` a la
  espera de confirmación explícita del desarrollador.
- **Dependencias nuevas a declarar**: los 3 webservices nuevos deben agregarse a
  `JK3-ADA/Forms/170421183-misTareas/dependencias/dependencias.json` una vez creados y linkeados.
