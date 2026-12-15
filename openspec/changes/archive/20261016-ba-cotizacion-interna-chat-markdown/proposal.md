**Tarea JKmate:** #6309 -- Mejorar mensajeria de cotizacion interna en chat de tickets (formato, color e hitos)

## Why

Hoy, al enviar una cotización interna desde `abm/detalleTicketInterno`, `PROC_INS_MEN_TICKET_PORTAL`
inserta dos hitos consecutivos (`TIPO_HITO = 'ASIGNACION'` con la descripción libre del usuario +
`TIPO_HITO = 'MENSAJE'` con el texto autogenerado de horas/valor hora/usuario destino), que el chat
renderiza como dos globos separados sin ningún indicio visual de que se trata de una cotización. Esto
hace que la información quede fragmentada y sea indistinguible de un mensaje interno común, y el
botón "Enviar Cotización Interna" vive mezclado entre los demás controles del chat general en vez de
tener un lugar propio junto al presupuesto asociado.

## What Changes

- Unificar los dos hitos de una cotización interna en un único registro, con el texto final ya
  armado en Markdown (encabezado "Descripción" + datos de horas/valor hora/usuario destino).
- Agregar soporte de render Markdown básico (negrita, listas, separadores) a los globos del chat de
  hitos, de forma general (no exclusivo de cotización interna).
- Agregar un campo en `PROC_GET_HITOS_TICKET_PORTAL` que distinga si un hito corresponde a una
  cotización interna.
- Pintar los hitos de cotización interna en morado, con dos tonalidades (emisor/receptor) análogas a
  la lógica "propio vs ajeno" que ya existe para mensajes comunes.
- Crear un nuevo panel "Cotizaciones internas" debajo de "Presupuesto asociado", con el botón
  "Enviar Cotización Interna" (reubicado desde el chat general) y el listado de hitos de cotización
  interna del ticket -- sin dejar de mostrar esos mismos hitos también en el chat general.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/panel-cotizaciones-internas`: nuevo panel debajo de "Presupuesto asociado"
  que agrupa el botón "Enviar Cotización Interna" y el listado de hitos de cotización interna del
  ticket.
- `detalle_ticket_interno/color-hito-cotizacion-interna`: paleta morada (dos tonos, emisor/receptor)
  para los hitos de cotización interna, tanto en el chat general como en el nuevo panel.
- `detalle_ticket_interno/markdown-en-chat-hitos`: soporte de render Markdown básico en los globos
  del chat de hitos del ticket, de forma general.

### Modified Capabilities
- `detalle_ticket_interno/envio-cotizacion-interna`: el requirement de inserción (hoy inserta un
  mensaje interno autogenerado vía `PROC_INS_MEN_TICKET_PORTAL` con `P_MENSAJE` separado de
  `P_PEDIDO_NORMALIZADO`) pasa a generar un único hito con la descripción del usuario y los datos de
  la cotización integrados en un mismo texto Markdown; además, el botón dejará de estar en el chat
  general para vivir en el nuevo panel `panel-cotizaciones-internas`.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421176-detalleTicketInterno/` (ruta completa). Cambios
  de estructura (nuevo panel/controles, reubicación del botón existente) se hacen con las tools MCP
  `crear_control`/`modificar_control`/`mover_control`/`eliminar_control`, nunca editando
  `form.json`/`form.html` a mano. El JS de renderizado de hitos y envío de cotización ya existe en
  `eventos/170421176-FORM_SCRIPTS.js` (funciones `construirElementosHito`, `construirMensaje`,
  `abrirModalCotizacionInterna`, `enviarCotizacionInterna`) -- al ser eventos ya existentes, su
  código se edita directo en ese `.js`, seguido de `compilar_y_previsualizar`.
- **Cambios de BD**: `PROC_GET_HITOS_TICKET_PORTAL` (agregar campo distintivo de cotización interna)
  y el/los procedure(s) invocado(s) por `enviarCotizacionInterna` vía `PROC_INS_MEN_TICKET_PORTAL`
  (unificar la inserción de 2 hitos en 1, armando el texto Markdown final en el propio SP). Ningún
  script se ejecuta directo contra la base: se escriben en
  `db-scripts/detalleTicketInterno/pendientes/` y se espera confirmación explícita del desarrollador
  antes de aplicarlos (ver `tasks.md`).
- **Dependencias**: no se detectan nuevas dependencias de webservice/browser/reporte a declarar --
  `PROC_GET_HITOS_TICKET_PORTAL` y `PROC_INS_MEN_TICKET_PORTAL` ya están linkeados en
  `dependencias/dependencias.json` de este formulario.
- **Riesgo de consumidores existentes** (`JKMT_DONDE_SE_USA`, texto, puede tener falsos positivos):
  - `PROC_GET_HITOS_TICKET_PORTAL` se modifica agregando un campo de salida nuevo (sin tocar los
    existentes) -- riesgo BAJO. Consumidores: `abm/detalleTicket` (`FORM_ONLOAD`, `FORM_SCRIPTS`,
    vista cliente), `abm/detalleTicketInterno` (`FORM_SCRIPTS`, este mismo formulario) y
    `abm/pruebaAdjuntos` (`FORM_SCRIPTS`). Ninguno debería romperse por un campo aditivo, pero
    `abm/detalleTicket` es la vista del cliente -- confirmar en `design.md` que el nuevo campo no
    cambia nada visible ahí (la cotización interna es `VISIBLE_CLIENTE = 0`, no debería llegar a esa
    vista, pero conviene verificarlo antes de dar el cambio por inocuo).
  - `PROC_INS_MEN_TICKET_PORTAL` (invocado hoy por `enviarCotizacionInterna` con
    `P_ES_INTERNO: 1`) es compartido con el flujo de mensajes internos comunes de
    `abm/detalleTicket` y `abm/detalleTicketInterno` (`FORM_ONLOAD`/`FORM_SCRIPTS` de ambos) y
    `abm/pruebaAdjuntos`. Si la unificación de 2 inserts en 1 se resuelve cambiando solo la lógica
    interna del SP (misma firma) -- riesgo MEDIO; si requiere agregar un parámetro para distinguir
    "es cotización interna" de un mensaje interno común -- riesgo ALTO (agregar parámetro de
    entrada). `design.md` debe fijar cuál de las dos opciones se usa y confirmar que el flujo de
    mensaje interno común (sin cotización) sigue insertando exactamente como hoy.
