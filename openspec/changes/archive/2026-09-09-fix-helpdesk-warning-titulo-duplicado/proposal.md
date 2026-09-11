**Tarea JKmate:** #5949 — Portal de ayuda: bloque [!WARNING] sin estilo y titulo del articulo duplicado

## Why

El portal público de ayuda (`abm/helpDesk`) tiene un defecto visual en el entorno productivo del
desarrollador: el bloque de advertencia `> [!WARNING]` no llega a renderizarse dentro de un
`<blockquote>` — `marked.parse` lo trata como un párrafo de texto plano, dejando los marcadores `>`
de cada línea visibles (literales o como entidad `&gt;`) en vez del recuadro estilizado. Esto
degrada la lectura de contenido de ayuda real publicado tras la migración a Markdown puro del change
`helpdesk-portal-markdown-versionado`.

> **Nota:** el reporte original de la tarea #5949 también mencionaba un título de artículo duplicado
> en `#articuloView` (Título / fecha / Título). Repro en vivo contra jk3-PLENITEST (artículos
> `egreso-de-stock-funeraria` v2 y `bug-en-grillas-paginadas`) no reprodujo ese defecto — el título
> aparece una sola vez como `<h1>` más su aparición esperada en el breadcrumb — y el desarrollador
> confirmó que fue un error de redacción del reporte original, no un bug real. Se descarta del
> alcance de este change.

## What Changes

- Corregir `parsearContenido` (`eventos/1125813947-FORM_SCRIPTS.js`) para que el bloque
  `> [!WARNING]` se reconozca y limpie en los casos reales confirmados: (a) blockquote con una línea
  `>` vacía entre el marcador y el texto combinado con negrita + HTML embebido `**<b>...</b>**` (ya
  funciona hoy en jk3-PLENITEST, no debe romperse), y (b) el bloque completo aplanado por `marked`
  dentro de un único `<p>` sin `<blockquote>`, con los marcadores `>` de cada línea sobreviviendo
  como texto literal o entidad `&gt;` separados por `<br>` — caso confirmado en el entorno productivo
  del desarrollador. Envolver el resultado en un nuevo estilo de advertencia más prolijo
  (`.articulo-warning`, con ícono), en vez de reusar `.edjs-warning` (clase heredada del viejo
  renderer de Editor.js, ya sin otro uso en el formulario).
- Sin cambios de esquema de base ni de la convención de admonition en sí — solo se corrige que la
  convención ya definida se aplique correctamente, ahora también para el caso sin `<blockquote>`.

## Capabilities

### New Capabilities
_(ninguna)_

### Modified Capabilities
- `help_desk/articulo-markdown-versionado`: precisa el requirement de render de admonitions con los
  casos reales confirmados (blockquote con línea `>` vacía intermedia + negrita con HTML embebido, y
  bloque aplanado sin `<blockquote>` con marcadores `>`/`&gt;` de línea).

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813947-helpDesk/eventos/1125813947-FORM_SCRIPTS.js`
  (función `parsearContenido`), formulario `abm/helpDesk`
  (COD_PROCESO_SISTEMA 1125813947), control HTMLBOX `CONTROL_FORM_1125891` (estructura/`#articulo-container`)
  y control CSSBOX `CONTROL_FORM_1125890` (donde vive el CSS del portal, incluida la nueva clase
  `.articulo-warning`).
- **Tools MCP para el cambio estructural**: ninguna prevista — el fix es sobre JS de un evento ya
  existente (`crear_evento_formulario`/`modificar_control` no aplican), se edita directamente el
  `.js` en `eventos/` según la regla de este repo para eventos ya existentes.
- **Cambios de BD**: sin cambios de esquema. No se toca `ARTICULOS_HELPDESK_VERSIONES` ni ningún
  procedure (`HD_GET_ARTICULO_xSLUG`, `HD_GET_VERSIONES_xART`). El contenido de los artículos
  publicados (ej. `egreso-de-stock-funeraria` v2, `bug-en-grillas-paginadas` v2) se usa como dato de
  referencia/repro, no se modifica.
- **Dependencias nuevas**: ninguna — no se agrega ni cambia ningún webservice/browser/reporte
  declarado en `dependencias/dependencias.json`.
