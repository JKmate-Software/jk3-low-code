## Resumen
El portal de ayuda (formulario helpDesk / Portal Ayuda JK3, COD_PROCESO_SISTEMA 1125813947) tiene
dos problemas visuales al mostrar un articulo: (1) los bloques de advertencia en Markdown
(`> [!WARNING]`) no se renderizan como el bloque estilizado .edjs-warning, se ve el texto crudo
"[!WARNING]" en pantalla; (2) el titulo del articulo aparece duplicado en la vista (Titulo, luego
fecha, luego Titulo de nuevo).

## Analisis
Contexto: el change reciente `helpdesk-portal-markdown-versionado` migro el portal de JSON de
Editor.js a Markdown puro, renderizado dentro del HTMLBOX del formulario (`CONTROL_FORM_1125891`)
via la logica de `eventos/1125813947-FORM_SCRIPTS.js` (`cargarArticulo`/`mostrarArticulo`). Ese
change definio una convencion de admonition (bloque `> [!WARNING]` al inicio de una blockquote
mapeado a la clase `.edjs-warning`) que hoy no se esta aplicando correctamente: se ve el texto
`[!WARNING]` sin procesar en la pagina en lugar del bloque estilizado.

Sobre el titulo duplicado: se reporta que la vista de un articulo muestra Titulo, luego la fecha,
y el Titulo de nuevo. Hipotesis a confirmar por el desarrollador: el markup de `#articuloView` ya
renderiza un titulo/fecha como parte del header fijo del portal, y el contenido Markdown del
articulo probablemente arranca tambien con un encabezado `# Titulo` que se vuelve a resolver
dentro de `#articulo-container`, duplicando visualmente el titulo.

Puede reproducirse con articulos ya publicados que tienen bloques de warning, por ejemplo el slug
`egreso-de-stock-funeraria` (version 2, Publicado).

## Objetivos
- Corregir el render del bloque `> [!WARNING]` para que se muestre estilizado con la clase
  `.edjs-warning` (no el texto crudo `[!WARNING]`).
- Corregir la duplicacion visual del titulo del articulo en `#articuloView` (Titulo / fecha /
  Titulo).
- Confirmar que ambos fixes no rompen el resto del portal (breadcrumbs, buscador Fuse.js,
  relacionados/FAQ, selector de version).

## Fuera de alcance
- No se rediseña el layout general del portal ni la convencion de admonitions existente (solo se
  corrige que se aplique correctamente).
- No se modifica el ABM articulosHelpdesk ni el esquema de versionado
  (ARTICULOS_HELPDESK_VERSIONES).

## Criterios de aceptacion
- Un articulo con un bloque `> [!WARNING]` al inicio de una blockquote se muestra en el portal con
  el estilo visual `.edjs-warning` (no el texto `[!WARNING]` crudo).
- Al abrir la vista de un articulo, el titulo aparece una sola vez (no Titulo / fecha / Titulo).
- El resto del portal (breadcrumbs, buscador, relacionados/FAQ, selector de version) sigue
  funcionando sin regresiones.

## Especificaciones tecnicas
- Formulario: `abm/helpDesk` (COD_PROCESO_SISTEMA 1125813947), control HTMLBOX
  `CONTROL_FORM_1125891`.
- Evento: `eventos/1125813947-FORM_SCRIPTS.js` (funciones `cargarArticulo`, `mostrarArticulo`,
  render de Markdown).
- Repro sugerido: slug `egreso-de-stock-funeraria` (version 2, Publicado) u otro articulo con
  bloque `> [!WARNING]`.
- Change de referencia: `openspec/changes/archive/2026-09-07-helpdesk-portal-markdown-versionado`
  (design.md, proposal.md).

## Referencias
- Reportado directamente por el desarrollador (sin ticket asociado).
