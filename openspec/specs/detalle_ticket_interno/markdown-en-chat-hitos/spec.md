# markdown-en-chat-hitos Specification

## Purpose

Permite que el texto de cualquier globo del chat de hitos de un ticket se escriba con formato
Markdown básico y se vea ya formateado (no como texto crudo), empezando por el caso de cotización
interna pero sin limitarse a él.

## Requirements

### Requirement: Render de Markdown básico en los globos del chat
El evento `FORM_SCRIPTS` que renderiza el chat de hitos de `abm/detalleTicketInterno` (función
`construirMensaje`) SHALL interpretar y renderizar Markdown básico (negrita, listas, encabezados y
separadores horizontales) presente en `TEXTO_HITO`/`MENSAJE`/`MENSAJE_EDITADO`, en vez de mostrarlo
como texto plano. Un texto sin sintaxis Markdown SHALL seguir viéndose igual que antes de este
cambio. Además, SHALL preservar los saltos de línea simples (`\n`) del texto original,
mostrándolos como salto de línea visual, tanto en el chat general de hitos como en el panel
"Cotizaciones internas" (`construirCardCotizacionInterna`, `#contenedor-cotizaciones-internas`) y en
el preview de pedido (`#prev-pedido`).

#### Scenario: Hito con texto Markdown
- **WHEN** un hito tiene en su texto una sintaxis Markdown soportada (ej. `## Descripción`, una
  lista con `-`, o un separador `---`)
- **THEN** el globo renderiza ese encabezado, lista o separador con el formato correspondiente, no
  como texto literal con los símbolos de Markdown visibles

#### Scenario: Hito con texto plano (sin Markdown)
- **WHEN** un hito tiene en su texto un mensaje sin ninguna sintaxis Markdown
- **THEN** el globo lo muestra igual que antes de este cambio, como texto plano

#### Scenario: Mensaje con saltos de línea simples en el chat general
- **WHEN** un hito tiene en `TEXTO_HITO`/`MENSAJE`/`MENSAJE_EDITADO` dos líneas de texto separadas por
  un único `\n` (sin línea en blanco entre medio)
- **THEN** el globo del chat general de hitos muestra esas dos líneas separadas visualmente, no
  unidas en una sola línea

#### Scenario: Cotización interna con saltos de línea simples en el panel
- **WHEN** un hito marcado como cotización interna tiene saltos de línea simples en su texto
- **THEN** la card correspondiente en el panel "Cotizaciones internas" muestra esas líneas separadas
  visualmente, igual que se ven en el chat general

#### Scenario: Pedido con saltos de línea simples en el preview
- **WHEN** el texto del pedido/presupuesto en curso contiene saltos de línea simples
- **THEN** `#prev-pedido` los muestra como tales mientras se escribe, sin colapsarlos
