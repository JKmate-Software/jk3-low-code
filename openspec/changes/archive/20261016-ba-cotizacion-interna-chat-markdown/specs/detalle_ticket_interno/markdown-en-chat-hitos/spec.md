## Purpose

Permite que el texto de cualquier globo del chat de hitos de un ticket se escriba con formato
Markdown básico y se vea ya formateado (no como texto crudo), empezando por el caso de cotización
interna pero sin limitarse a él.

## ADDED Requirements

### Requirement: Render de Markdown básico en los globos del chat
El evento `FORM_SCRIPTS` que renderiza el chat de hitos de `abm/detalleTicketInterno` (función
`construirMensaje`) SHALL interpretar y renderizar Markdown básico (negrita, listas, encabezados y
separadores horizontales) presente en `TEXTO_HITO`/`MENSAJE`/`MENSAJE_EDITADO`, en vez de mostrarlo
como texto plano. Un texto sin sintaxis Markdown SHALL seguir viéndose igual que antes de este
cambio.

#### Scenario: Hito con texto Markdown
- **WHEN** un hito tiene en su texto una sintaxis Markdown soportada (ej. `## Descripción`, una
  lista con `-`, o un separador `---`)
- **THEN** el globo renderiza ese encabezado, lista o separador con el formato correspondiente, no
  como texto literal con los símbolos de Markdown visibles

#### Scenario: Hito con texto plano (sin Markdown)
- **WHEN** un hito tiene en su texto un mensaje sin ninguna sintaxis Markdown
- **THEN** el globo lo muestra igual que antes de este cambio, como texto plano
