**Tarea JKmate:** #5949 — Portal de ayuda: bloque [!WARNING] sin estilo y titulo del articulo duplicado

## Why

El portal público de ayuda (`abm/helpDesk`) tiene dos defectos visuales que afectan a artículos ya
publicados: el bloque de advertencia `> [!WARNING]` se muestra como texto Markdown crudo en vez del
recuadro estilizado `.edjs-warning`, y el título del artículo aparece más de una vez en la vista de
detalle. Ambos degradan la lectura de contenido de ayuda real (ej. `egreso-de-stock-funeraria`,
`bug-en-grillas-paginadas`) publicado tras la migración a Markdown puro del change
`helpdesk-portal-markdown-versionado`.

## What Changes

- Corregir `parsearContenido` (`eventos/1125813947-FORM_SCRIPTS.js`) para que el bloque
  `> [!WARNING]` se reconozca y envuelva en `.edjs-warning` también en los casos reales que hoy
  fallan (blockquote con una línea `>` vacía entre el marcador y el texto, texto en negrita con
  HTML embebido `**<b>...</b>**`, u otras variantes que aparezcan en artículos publicados).
- Corregir la duplicación visual del título en `mostrarArticulo`/`#articuloView` para que el título
  del artículo se muestre una sola vez.
- Sin cambios de esquema de base ni de la convención de admonition en sí — solo se corrige que la
  convención ya definida se aplique correctamente.

## Capabilities

### New Capabilities
_(ninguna)_

### Modified Capabilities
- `help_desk/articulo-markdown-versionado`: precisa el requirement de render de admonitions con los
  casos reales que hoy no se cubren (blockquote con línea `>` vacía intermedia, marcado en negrita
  con HTML embebido), y agrega un requirement nuevo sobre que el título del artículo se muestre una
  única vez en `#articuloView`.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813947-helpDesk/eventos/1125813947-FORM_SCRIPTS.js`
  (funciones `parsearContenido` y `mostrarArticulo`), formulario `abm/helpDesk`
  (COD_PROCESO_SISTEMA 1125813947), control HTMLBOX `CONTROL_FORM_1125891`.
- **Tools MCP para el cambio estructural**: ninguna prevista — el fix es sobre JS de un evento ya
  existente (`crear_evento_formulario`/`modificar_control` no aplican), se edita directamente el
  `.js` en `eventos/` según la regla de este repo para eventos ya existentes.
- **Cambios de BD**: sin cambios de esquema. No se toca `ARTICULOS_HELPDESK_VERSIONES` ni ningún
  procedure (`HD_GET_ARTICULO_xSLUG`, `HD_GET_VERSIONES_xART`). El contenido de los artículos
  publicados (ej. `egreso-de-stock-funeraria` v2, `bug-en-grillas-paginadas` v2) se usa como dato de
  referencia/repro, no se modifica.
- **Dependencias nuevas**: ninguna — no se agrega ni cambia ningún webservice/browser/reporte
  declarado en `dependencias/dependencias.json`.
