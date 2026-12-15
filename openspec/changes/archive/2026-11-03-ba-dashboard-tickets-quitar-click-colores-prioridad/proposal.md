**Tarea JKmate:** #6588 -- Dashboard tickets interno: quitar click en stat cards y ajustar colores de prioridad

## Why

En `abm/dashboardTicketsInterno`, las stat-cards redirigen hoy a `misTicketsInterno` al hacer click
(agregado en la tarea #6315), comportamiento que ya no se quiere mantener. Por separado, el pie
chart "Distribución de tickets por prioridad" (`grafico-prioridades`, construido en
`GraficoPrioridades` de `170421174-FORM_SCRIPTS.js`) usa un `MAPA_PRIORIDADES` con colores hex
hardcodeados ad-hoc, que no coinciden con la paleta oficial de prioridad ya centralizada en
`ESTILOS_PRIORIDAD`/`colorStatCardPrioridad()` de la Plantilla "Portal de Tickets" (`plantilla.js`,
compartida con `misTareas`, `misTicketsInterno`, `detalleTicket*`, etc.) -- la misma paleta que ya
usan los badges y stat-cards de prioridad en el resto del sistema.

## What Changes

- Las stat-cards de `dashboardTicketsInterno` (`CONTROL_FORM_17042119`) dejan de tener handler de
  click, cursor pointer y redirección a `misTicketsInterno`. Se elimina el bloque "STAT-CARDS
  CLICKEABLES (tarea #6315)" de `170421174-FORM_SCRIPTS.js`.
- El pie chart de prioridades (`GraficoPrioridades.MAPA_PRIORIDADES`) deja de usar sus hex
  hardcodeados y toma el color de fondo/borde de cada segmento desde la paleta centralizada de
  `plantilla.js` (`getEstiloPrioridad(prioridad).color` para el relleno y `getColorBadgeCss(...)`/
  `colorStatCardPrioridad(prioridad)` para el borde, mismo criterio que ya usan las stat-cards de
  estado/prioridad centralizadas).
- Aclaración de alcance: el click en un segmento del pie chart de prioridades (`onClickSegmento`,
  que hoy navega a `misTicketsInterno?prioridad=...`) se mantiene -- el pedido solo afecta a las
  stat-cards numéricas, no al gráfico. Se deja explícito para no confundir ambos mecanismos de
  navegación durante la implementación.

## Capabilities

### New Capabilities
- `dashboardTicketsInterno/stat-cards-no-clickeables`: las stat-cards del dashboard dejan de ser
  interactivas (sin cursor pointer, sin handler de click, sin redirección).
- `dashboardTicketsInterno/colores-grafico-prioridad-paleta-plantilla`: los colores del pie chart de
  "Distribución de tickets por prioridad" se resuelven contra la paleta centralizada de prioridad de
  `plantilla.js`, en vez de un mapeo hex propio del formulario.

### Modified Capabilities
(ninguna -- no se modifican requisitos de `shared/centralizacion-estilos-badges-stat-cards`; ese
helper ya existe y se reutiliza tal cual, sin cambiar su contrato)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421174-dashboardTicketsInterno/eventos/170421174-FORM_SCRIPTS.js`
  (bloque "STAT-CARDS CLICKEABLES" a eliminar; objeto `GraficoPrioridades.MAPA_PRIORIDADES` a
  reemplazar por lectura de la paleta centralizada). Es un evento `.js` ya existente -- se edita
  directo, sin tools de estructura, pero igual requiere `compilar_y_previsualizar` después.
- **Dependencia de plantilla**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` ya expone
  `getEstiloPrioridad`, `getColorBadgeCss` y `colorStatCardPrioridad` -- no requiere cambios, solo
  consumo desde `dashboardTicketsInterno`. Confirmar que la plantilla esté linkeada al formulario
  (ya lo está, dado que otras funciones de `plantilla.js` -- `getEstiloEstado`, etc. -- ya se
  referencian indirectamente en el ecosistema de formularios de tickets).
- **Tools MCP**: ninguna -- no hay cambio de estructura (controles/columnas), solo edición de JS de
  evento ya existente.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: sin dependencias nuevas a declarar en `dependencias.json` (no se agrega
  webservice/browser/reporte).
