# markdown-en-chat-hitos Specification

## Purpose

Permite que el texto de cualquier globo del chat de hitos de un ticket (vista cliente, `abm/detalleTicket`)
se escriba con formato Markdown básico y se vea ya formateado, incluyendo los saltos de línea simples
que el usuario haya escrito, tanto en el chat como en el preview de un pedido/presupuesto en curso.

## Requirements

### Requirement: Render de Markdown básico en los globos del chat
El evento `FORM_SCRIPTS` que renderiza el chat de hitos de `abm/detalleTicket` SHALL interpretar y
renderizar Markdown básico (negrita, listas, encabezados y separadores horizontales) presente en
`TEXTO_HITO`, en vez de mostrarlo como texto plano. Un texto sin sintaxis Markdown SHALL seguir
viéndose como texto plano.

#### Scenario: Hito con texto Markdown
- **WHEN** un hito tiene en su texto una sintaxis Markdown soportada (ej. `## Descripción`, una
  lista con `-`, o un separador `---`)
- **THEN** el globo renderiza ese encabezado, lista o separador con el formato correspondiente, no
  como texto literal con los símbolos de Markdown visibles

#### Scenario: Hito con texto plano (sin Markdown)
- **WHEN** un hito tiene en su texto un mensaje sin ninguna sintaxis Markdown
- **THEN** el globo lo muestra como texto plano

### Requirement: Saltos de línea simples visibles en el Markdown renderizado
El Markdown renderizado en el chat de hitos y en el preview de pedido (`#prev-pedido`) de
`abm/detalleTicket` SHALL preservar los saltos de línea simples (`\n`) del texto original,
mostrándolos como salto de línea visual, sin requerir la sintaxis de línea en blanco o doble espacio
de Markdown estándar para que se vean.

#### Scenario: Mensaje con saltos de línea simples en el chat
- **WHEN** un hito tiene en `TEXTO_HITO` dos líneas de texto separadas por un único `\n` (sin línea en
  blanco entre medio)
- **THEN** el globo del chat muestra esas dos líneas separadas visualmente, no unidas en una sola línea

#### Scenario: Pedido con saltos de línea simples en el preview
- **WHEN** el texto del pedido/presupuesto en curso contiene saltos de línea simples
- **THEN** `#prev-pedido` los muestra como tales mientras se escribe, sin colapsarlos
