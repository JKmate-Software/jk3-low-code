**Tarea JKmate:** #6259 -- Agregar colores por vencimiento y dot de usuario actual en columna "última agenda"

## Why

En `abm/misTicketsInterno`, la columna AGENDA de `GRID_MISTICKETS` hoy solo distingue si la última
agenda de un ticket es del usuario actual (texto en azul) y si vence hoy (texto en violeta), pero no
indica si la agenda ya está vencida. El responsable tiene que abrir cada ticket para saber si una
agenda quedó atrás, y no hay ninguna marca visual rápida de "esta agenda es mía" independiente del
color del texto.

## What Changes

- El texto de la agenda (título + fecha) pasa a colorearse en función de un único criterio nuevo:
  verde si está a fecha, rojo si está vencida. Se elimina el coloreado actual por dueño/"vence hoy"
  del texto (`text-primary`/violeta en `claseTituloAgenda`/`claseFechaAgenda`/`estiloTextoAgenda`).
- Se agrega un dot/badge de notificación nuevo, superpuesto arriba a la derecha del ícono
  `icon-calendar` existente: azul si la agenda es del usuario actual, morado si además vence hoy, sin
  dot si no es del usuario actual. Tooltip Bootstrap acorde en cada caso.
- En modo reducido (`chk_modo_reducido` tildado), donde hoy no se renderiza ningún `icon-calendar`, el
  dot se muestra igual (mismos 3 estados), posicionado a la izquierda y centrado verticalmente, para
  que la pertenencia al usuario siga siendo visible aunque el ícono esté oculto.
- **BREAKING** (visual, no de datos/API): se quita el coloreado por dueño que tenía hoy el texto de la
  agenda; quien dependa de ese comportamiento visual deja de verlo.

## Capabilities

### New Capabilities
(ninguna — este change modifica el comportamiento ya cubierto por las dos capabilities existentes de
abajo, no introduce un concepto de negocio nuevo)

### Modified Capabilities
- `misTicketsInterno/listado-agenda-tickets`: el requirement "Columna AGENDA en la grilla del
  listado" cambia su criterio de color de texto (de dueño/vence-hoy a vencida/a-fecha) y gana un dot
  de pertenencia al usuario actual sobre el ícono.
- `misTicketsInterno/vista-reducida-grilla`: el requirement "Columna AGENDA sin ícono en modo
  reducido" gana el dot (que hoy no existe en ningún modo), visible pese a la ausencia del ícono.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-FORM_SCRIPTS.js`
  — función `armarFilasGrilla` (bloque que arma `el.AGENDA`, líneas ~304-337 a la fecha de este
  change), modo normal y modo reducido. Es un evento ya existente: se edita el `.js` directo, sin
  pasar por `crear_evento_*`.
- **Tools MCP para el cambio estructural**: ninguna — no se agregan/modifican controles ni columnas
  de grilla, solo el HTML que la columna `CONTROL_GRID_17042216_12` ya arma client-side. No aplica
  `compilar_y_previsualizar` salvo que se decida en `design.md` agregar una clase CSS nueva vía algún
  control de layout (a confirmar en diseño).
- **Cambios de BD**: sin cambios de esquema. "Vencida" se calcula client-side comparando
  `AGENDA_FECHA` (ya presente en la respuesta de `PROC_GET_TICKETS_ADMIN_PORTAL`) contra la fecha/hora
  actual del navegador, igual mecanismo que ya usa `esFechaHoy` para "vence hoy" — no requiere ningún
  campo nuevo del SP.
- **Dependencias nuevas**: ninguna.
