**Tarea JKmate:** #6501 -- Reestructurar cards de "Control de horarios" en misTareas (badge-estado, 2 columnas, badge de horas)

## Why

El panel "Control de horarios" del detalle de una tarea en `misTareas` lista cada registro de
`GET_HORARIOS_ASIGNACION` como un bloque plano separado por `border-bottom`, sin diferenciación
visual por `ESTADO_ASIGNACION`. Esto dificulta identificar de un vistazo en qué estado estaba la
tarea durante cada tramo de horario registrado, a diferencia del resto del formulario que ya usa
un sistema de colores por estado (`ESTILOS_ESTADO` / badges) en el tablero kanban y las cards.

## What Changes

- La función `visorHistorial()` (`170421183-FORM_SCRIPTS.js`) pasa a renderizar cada registro de
  horario como un card individual, con borde izquierdo coloreado según `ESTADO_ASIGNACION`
  (mismo color que el badge de ese estado; gris `#888888` para `POR INICIAR`/`ARCHIVADO`, que no
  tienen entrada propia en `ESTILOS_ESTADO`).
- Cada card se divide en 2 columnas: fecha/hora a la izquierda, datos de la asignación a la
  derecha en 3 filas (tipo+estado / usuario+avance / inicio+cierre).
- Se agrega un badge de horas trabajadas en la esquina superior derecha del card
  (`badge-verde`, o `badge` sin color si `HORAS_TRABAJADAS` es `"0:00"`).
- Se reutiliza `getEstiloEstado()`/`ESTILOS_ESTADO` (`Portal de Tickets/plantilla.js`) para
  resolver el color por estado, sin hardcodear una tabla de colores nueva.

## Capabilities

### New Capabilities
- `misTareas/visor-historial-horarios-card`: presentación en cards (con borde por estado, 2
  columnas y badge de horas) del historial de horarios de una tarea en el detalle de misTareas.

### Modified Capabilities
(ninguna — no hay spec existente que documente el layout anterior de `visorHistorial()`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`,
  función `visorHistorial()` (líneas ~2306-2366 en la versión actual). Es edición directa de un
  evento `.js` ya existente — no requiere tools MCP de estructura (no se crean/modifican
  controles ni columnas de grilla), pero sí requiere `compilar_y_previsualizar` después del
  cambio (edición de evento ya existente igual exige recompilar).
- **Tools MCP**: ninguna (no hay cambio estructural de formulario).
- **Cambios de BD**: sin cambios de esquema. No se modifica `GET_HORARIOS_ASIGNACION` ni los
  datos que devuelve.
- **Dependencias**: sin dependencias nuevas a declarar en `dependencias/dependencias.json` — se
  reutiliza `getEstiloEstado()`/`ESTILOS_ESTADO` de `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`,
  ya consumido por este mismo formulario.
