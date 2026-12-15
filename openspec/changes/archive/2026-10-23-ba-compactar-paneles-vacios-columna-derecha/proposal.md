**Tarea JKmate:** #6402 -- Compactar paneles vacíos columna derecha en detalleTicket/detalleTicketInterno

## Why

En `/abm/detalleTicketInterno` y `/abm/detalleTicket`, los paneles de la columna derecha (Presupuesto
asociado, Cotizaciones internas, Agenda/planificación, y equivalentes) siempre muestran un borde
superior separando header de body, aunque el body no tenga contenido real (ni listado ni botón). Esto
genera espacio en blanco sin sentido visual y texto de "sin información" enterrado dentro de un body
vacío en vez de resumido en el header.

## What Changes

- Agregar icono al header de cada panel de la columna derecha que todavía no lo tenga, en ambas
  páginas.
- Cuando un panel no tiene contenido real y no tiene botón visible para el usuario actual: ocultar el
  body por completo y mostrar el mensaje de "sin información" alineado a la derecha del título, en el
  mismo header, sin borde superior.
- Cuando un panel no tiene contenido real pero sí tiene un botón visible (ej. "Enviar Cotización
  Interna"): mantener el botón en el body, en su posición actual, pero sin el borde superior.
- Cuando un panel tiene contenido real (con o sin botón): mantener el layout actual sin cambios (borde
  superior presente).
- El caso "Presupuesto asociado" depende del permiso de asociar presupuesto: sin permiso y sin
  presupuesto asociado → header compacto sin botón; con permiso y sin presupuesto asociado → botón sin
  borde; con presupuesto asociado → layout actual sin cambios.
- Este criterio se aplica a todos los paneles equivalentes de la columna derecha en ambas páginas, no
  solo a los tres mencionados como ejemplo (revisar si hay otros).

No hay cambios de lógica de negocio ni de permisos — solo presentación visual.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/compactacion-paneles-columna-derecha`: criterio de header/body/borde para
  los paneles vacíos de la columna derecha en `/abm/detalleTicketInterno`.
- `detalle_ticket/compactacion-paneles-columna-derecha`: mismo criterio aplicado a los paneles
  equivalentes de la columna derecha en `/abm/detalleTicket`.

### Modified Capabilities
(ninguna — no cambia el comportamiento descripto en specs existentes como
`detalle_ticket_interno/panel-cotizaciones-internas`, solo su presentación visual cuando está vacío,
cubierta por la nueva capability)

## Impact

- Formularios JK3 afectados:
  - `170421176-detalleTicketInterno` (página `/abm/detalleTicketInterno`): paneles "Presupuesto
    asociado", "Cotizaciones internas", "Agenda / planificación" y otros equivalentes de la columna
    derecha — cambio vía tools MCP `modificar_control`/`mover_control` sobre los controles de
    header/body de cada panel, más ajustes de estilos/clases existentes (no inline, no anchos fijos).
  - `170421168-detalleTicket` (página `/abm/detalleTicket`): mismos paneles equivalentes de columna
    derecha.
- Sin cambios de esquema de base de datos (no hay DDL ni INSERT involucrados en este change).
- Sin dependencias nuevas de webservice/browser/reporte a declarar en `dependencias/dependencias.json`
  — es un cambio puramente de presentación sobre controles ya existentes.
