**Tarea JKmate:** #6193 -- Detalle de ticket (cliente y admin): mostrar el mensaje en hitos con ES_HITO_SISTEMA = 1

## Why

En el detalle de ticket (vista cliente y vista admin), cuando un hito del timeline viene marcado
como `ES_HITO_SISTEMA = 1` (asignación, cambio de estado, cambio de prioridad, cambio de tipo de
sistema), el mensaje original que generó ese evento se pierde de la vista: solo se renderiza el
texto del hito de sistema (`TEXTO_HITO`), nunca el mensaje del cliente/usuario asociado a esa misma
fila. Esto hace que un usuario pueda haber escrito una consulta o adjuntado un archivo junto con la
acción que disparó el hito, y esa información quede invisible en el timeline. Ejemplo real: ticket
#74783, fila con `TIPO_HITO = "ASIGNACION"` que trae `MENSAJE` con el texto completo del reclamo
inicial, nunca mostrado.

## What Changes

- En el JS de evento que renderiza el timeline de hitos de `abm/detalleTicket` (vista cliente) y
  `abm/detalleTicketInterno` (vista admin): cuando una fila trae `ES_HITO_SISTEMA = 1`, renderizar
  tanto el hito de sistema (`TEXTO_HITO`, comportamiento actual, se mantiene sin cambios) como el
  mensaje original de esa fila (campo `MENSAJE`/`MENSAJE_EDITADO`, hoy ignorado), en vez de mostrar
  únicamente el hito.
- No hay cambios de contrato: el webservice `PROC_GET_HITOS_TICKET_PORTAL` (SP homónimo) ya devuelve
  el campo `MENSAJE` sin modificar en la misma fila donde viene `TEXTO_HITO` -- el fix es
  exclusivamente de renderizado en el front-end, no de datos.

## Capabilities

### New Capabilities
- `detalle_ticket/mensaje-en-hito-sistema`: al renderizar un hito de sistema en el timeline del
  detalle de ticket (vista cliente), se debe mostrar también el mensaje original asociado a esa fila
  cuando exista contenido.
- `detalle_ticket_interno/mensaje-en-hito-sistema`: mismo comportamiento que la capability anterior,
  para la vista admin del detalle de ticket.

### Modified Capabilities
(ninguna -- no existe spec previa para el timeline de hitos de estos formularios)

## Impact

- **Código/formulario afectado**:
  - Formulario `abm/detalleTicket` (vista cliente, capability `detalle_ticket`) -- evento
    `FORM_SCRIPTS` (y/o `FORM_ONLOAD`, ambos aparecen como consumidores del webservice) que arma el
    timeline de hitos a partir de la respuesta de `PROC_GET_HITOS_TICKET_PORTAL`.
  - Formulario `abm/detalleTicketInterno` (vista admin, capability `detalle_ticket_interno`) --
    mismo tipo de evento, equivalente en la vista admin.
  - Ninguno de los dos formularios está checkeado en este workspace (desarrollador 170421) al
    momento de esta propuesta -- no hay carpeta bajo `JK3-ADA/Forms/`. El checkout (y con él, el
    nombre real de la carpeta y del archivo `.js` de cada evento) se resuelve en la fase de apply
    con `obtener_estado_formulario` una vez tomado el formulario.
- **Tools MCP para el cambio estructural**: ninguna -- no se crean/modifican controles ni columnas
  de grilla, solo se edita directamente el `.js` de un evento ya existente (regla estándar de
  `CLAUDE.md`: el código de un evento existente se edita directo).
- **Cambios de BD**: sin cambios de esquema. El SP `PROC_GET_HITOS_TICKET_PORTAL` ya expone el campo
  `MENSAJE` necesario; no se toca el SP ni el webservice (`COD_METODO_WEBSERVICE` 170428).
- **Dependencias nuevas**: ninguna -- ambos formularios ya tienen linkeado el webservice
  `PROC_GET_HITOS_TICKET_PORTAL` (confirmado vía `JKMT_DONDE_SE_USA`).
- **Riesgo**: bajo -- cambio acotado a lógica de presentación sobre un campo que ya viaja en la
  respuesta actual del webservice, sin alterar su firma ni su contrato con otros consumidores.
