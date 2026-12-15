**Tarea JKmate:** #6245 -- Mejoras UX en sidebar: tooltips en modo reducido, ancho dinámico y transición de colapso

## Why

El sidebar del Portal de Tickets funciona bien hoy, pero tiene tres roces de UX detectados por
el usuario: en modo reducido (solo iconos) no hay forma de saber qué sección representa cada
icono sin expandirlo; el ancho del sidebar expandido es fijo y no está calculado en base al
contenido real de las opciones, por lo que desperdicia espacio en resoluciones chicas (ej.
1366x768); y la transición de colapso/expansión oculta el texto de las opciones de golpe en vez
de una transición gradual. No hay ningún bug de fondo — es una mejora de UX pedida directamente.

## What Changes

- Agregar tooltip (nombre de la sección) a cada icono del sidebar cuando está en modo
  reducido/colapsado, visible en hover, en desktop.
- Calcular el ancho del sidebar expandido en base al texto más largo de las opciones del menú
  actuales (referencia: "Estadísticas de equipo"), con un padding prudente, en vez de un ancho
  fijo arbitrario. El cálculo debe seguir siendo dinámico a futuro (no hardcodear el ancho en
  base al texto actual) para no requerir ajuste manual si se agregan opciones nuevas al menú.
- Mejorar la transición de colapso/expansión del sidebar para que el texto de las opciones se
  oculte/aparezca de forma gradual (fade y/o slide) en vez de un corte abrupto.
- Sin cambios en la lógica de navegación, el listado de opciones del menú, ni el comportamiento
  del sidebar en mobile.

## Capabilities

### New Capabilities
- `portal_de_tickets/sidebar-ux`: tooltips en modo reducido, ancho dinámico del sidebar expandido
  y transición animada de colapso/expansión.

### Modified Capabilities
(ninguna — no cambia el comportamiento ya descrito en `sidebar-admin-clientes-usuarios`,
`sidebar-dashboards-admin` ni `sidebar-mi-agenda`; esos specs cubren qué ítems aparecen en el
sidebar, no su presentación visual)

## Impact

- Código/plantilla afectada: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (función que
  arma `#sidebar-nav`, en torno a la línea 178) y sus estilos (CSS/SCSS asociados a la plantilla).
- Tools MCP: ninguna — es una plantilla JK3 (no un formulario Low-Code), el cambio es edición
  directa de JS/CSS dentro de la carpeta de la plantilla ya montada en esta instancia.
- Cambios de BD: sin cambios de esquema (no crea/modifica tablas, SPs, vistas, triggers ni
  índices).
- Dependencias nuevas: ninguna — no se linkea ningún webservice/browser/reporte nuevo.
