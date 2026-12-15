## Context

Hoy `modCliente` mezcla tres mecanismos distintos para "cambiar la persona" y uno para "editar sus
datos", todos operando sobre los mismos campos de texto:

- Botón "Cambiar Cliente" (`CONTROL_FORM_100381957`): abre `buscarClienteBrow`, llena los campos
  de cliente con lo elegido y llama a `Actualizar_Cliente_SS`.
- Tres eventos `CLICKBUSCAR` por campo de cliente (`txtApePatCli`, `txtNomCli`, `txtNroDocCli`):
  cada uno repite casi la misma lógica (abrir `buscarClienteBrow` con un único criterio de
  búsqueda distinto, llenar los mismos campos, llamar a `Actualizar_Cliente_SS`).
- Tres eventos `CLICKBUSCAR` por campo de solicitante (`txtApePatSol`, `txtNroDocSol`,
  `txtNomSol`): misma lógica duplicada, pero llamando a `Actualizar_Solicitante_SS` — sin un botón
  dedicado equivalente a "Cambiar Cliente".
- Botón "Actualizar" (`CONTROL_FORM_100381169`): toma el valor libre de todos los campos de
  cliente/solicitante (editados a mano) y los graba con `Actualizar_Cliente_Solicitante`.

Ver proposal.md - Why/What Changes para la motivación completa. El patrón de referencia para
derivar la edición a un ABM externo (`btnModDifunto` de `abm/llamada_dat_per`, evento
`100384994-11258173-BTNMODDIFUNTO_CLICK.js`) abre un iframe `#iframe_clienteresumido` apuntando a
`/abm/clientes_resumido?estado=3&clave=<clave>&modoabm=1&tipo=nuevocliente` dentro de una modal
Bootstrap (`.modal({backdrop: 'static', keyboard: false})`) — no usa `postMessage` de vuelta ni
depende de un campo que indique "es solicitante" para ese caso puntual (ese formulario usa
`#esSolicitante` para otro propósito interno, no para distinguir el iframe en sí).

## Goals / Non-Goals

**Goals:**
- Unificar en un único control por rol ("Reemplazar cliente" / "Reemplazar solicitante") la lógica
  de reemplazo hoy duplicada en 1 botón + 3 eventos (cliente) y 3 eventos sueltos (solicitante).
- Dejar los campos de datos de persona en solo lectura sin perder la posibilidad de corregir un
  dato puntual (teléfono, email, etc.) — esa posibilidad se muda al iframe de
  `/abm/clientes_resumido`.
- Reusar el patrón ya probado de `btnModDifunto` tal cual, sin inventar un mecanismo nuevo de
  modal+iframe.

**Non-Goals:**
- No se toca `/abm/clientes_resumido` ni su formulario (ver proposal.md - Fuera de alcance de la
  tarea original).
- No se decide ni se cambia qué significa "reemplazar" a nivel de negocio (sigue siendo elegir
  otra persona ya existente vía `buscarClienteBrow` + los mismos SPs `Actualizar_Cliente_SS` /
  `Actualizar_Solicitante_SS` que ya se usan hoy).
- El botón "Nuevo Cliente" (`CONTROL_FORM_100381958`, `window.open('/abm/clientes', ...)`) no se
  toca — cubre alta de cliente nuevo, no modificación de uno existente.

## Decisions

**Reusar el control "Cambiar Cliente" en vez de crear uno nuevo y borrar el viejo.** Su lógica
(`buscarClienteBrow` + `Actualizar_Cliente_SS`) ya es exactamente la que pide "Reemplazar cliente"
— alcanza con `modificar_control` para el `TITULO` (y `modificar_control`/edición directa del
evento si hace falta ajustar el refresco posterior). Alternativa descartada: crear un botón nuevo
y eliminar `CONTROL_FORM_100381957` — mismo resultado funcional con más trabajo y un control menos
reusado en la historia de cambios del formulario.

**Crear "Reemplazar solicitante" adaptando la lógica de `TXTNOMSOL_CLICKBUSCAR`** (la más completa
de los tres eventos de solicitante: junta nombre, limpia y llena todos los campos de solicitante,
llama a `Actualizar_Solicitante_SS`), en vez de los otros dos eventos redundantes. El nuevo botón
no debe condicionar qué criterio de búsqueda mandar a `buscarClienteBrow` según qué campo disparó
el evento (ya no hay "qué campo disparó" — hay un solo botón), así que el browser se abre sin
pre-cargar ningún criterio de búsqueda (el usuario completa el criterio dentro del propio browser,
si este lo permite) — a confirmar contra el comportamiento real de `buscarClienteBrow` en la etapa
de apply.

**Un solo iframe/modal reusado para cliente y solicitante, parametrizado por rol**, en vez de dos
pares de iframe+modal independientes — sigue el mismo patrón de `btnModDifunto` pero necesita
distinguir "para qué rol estoy abriendo esto" al volver (para saber si hay que refrescar los
campos de cliente o los de solicitante después de cerrar el iframe). Alternativa: duplicar el
par iframe+modal (uno para cliente, otro para solicitante) — más simple de razonar pero duplica
HTML/controles; se prefiere el control compartido salvo que la etapa de apply encuentre una
limitación concreta del tipo de control MODAL/IFRAME de JK3 que lo impida.

**Solo lectura de los campos**: el mecanismo concreto (propiedad de solo lectura del control,
deshabilitar el input, o cambiar `COD_TIPO_CONTROL` a uno no editable) no está resuelto en este
design — `skills/esquema-propiedades.json` del formulario no lista una propiedad explícita de
"solo lectura"/"readonly". La etapa de apply debe confirmarlo contra `skills/esquema-controles.json`
y `skills/modify_control.md` antes de tocar cada campo, dado que varios de estos campos
(`txtApePatCli`, `txtNomCli`, `txtNroDocCli`, y sus análogos de solicitante) son
`COD_TIPO_CONTROL: 34` — un tipo de texto con buscador propio (ver sus eventos `CLICKBUSCAR`/
`CLICKLIMPIAR` hoy asociados) que puede requerir cambiar de tipo de control, no solo deshabilitar
el input, para que deje de ofrecer la lupa de búsqueda individual.

## Risks / Trade-offs

- [Eliminar `CONTROL_FORM_100381169` ("Actualizar") borra la única forma hoy disponible de editar
  teléfono/email/RUC/tipo de documento sin ir al ABM de clientes] → Mitigación: por diseño, esa es
  la derivación pedida en la tarea — el camino de edición pasa a ser el iframe de
  `/abm/clientes_resumido`; confirmar en pruebas manuales que ese ABM resumido cubre todos los
  campos que hoy se editaban ahí (ver criterios de aceptación de la tarea).
- [Cambiar `COD_TIPO_CONTROL` de los campos de texto con buscador (tipo 34) a uno de solo lectura
  puede perder formato/clase visual que hoy traen] → Mitigación: revisar visualmente con
  `capturar_vista_previa_formulario` después de cada control modificado, antes de compilar el lote
  completo.
- [Un único iframe+modal compartido entre cliente y solicitante puede pisarse si el usuario abre
  uno y, sin cerrarlo, dispara el otro] → Mitigación: al abrir el iframe, fijar explícitamente el
  `src` con la clave correspondiente (igual que hace `btnModDifunto`) y usar la propiedad
  `backdrop: 'static', keyboard: false` para evitar cierres accidentales a medio camino.

## Open Questions

- ¿`buscarClienteBrow` acepta abrirse sin ningún criterio de búsqueda precargado (para
  "Reemplazar solicitante", que ya no tiene un campo de origen que dispare la búsqueda)? Si no,
  habría que agregar algún input de criterio visible junto al botón — no cambia el alcance ni los
  requirements (la modal sigue ofreciendo un único punto de reemplazo por rol), solo el detalle de
  implementación del browser. A confirmar en la etapa de apply.
