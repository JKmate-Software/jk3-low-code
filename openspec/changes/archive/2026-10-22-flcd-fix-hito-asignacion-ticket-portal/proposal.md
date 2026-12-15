## Why

En el reclamo 74824, al cambiar la prioridad y reasignar el responsable en la misma acción
(`PROC_INS_MEN_TICKET_PORTAL`), `PROC_GET_HITOS_TICKET_PORTAL` etiqueta mal los hitos del timeline:
el hito sintético "Prioridad cambiada a BAJA" queda clasificado como `ASIGNACION` ("Ticket asignado
a..."), y el mensaje real del agente pierde por completo la información de que también hubo una
reasignación.

Además, revisando el JS que consume ese timeline se encontró un segundo problema, independiente del
anterior: en el hilo principal de mensajes (`construirElementosHito`, en `FORM_SCRIPTS` de
`abm/detalleTicket` y `abm/detalleTicketInterno`, mismo código en los dos), solo se renderizan los
hitos con `TIPO_HITO = 'ASIGNACION'` o `'CAMBIO_ESTADO'` — cualquier otro valor (incluido
`'CAMBIO_PRIORIDAD'` y `'CAMBIO_TIPO_SISTEMA'`, que el backend sí devuelve hoy en el caso simple, sin
colisión) no entra en ninguna rama y la función devuelve `[]`: el hito directamente no se dibuja. El
panel lateral "Historial" sí los muestra bien, porque usa el flag `ES_HITO_SISTEMA` en vez de una
lista de valores de `TIPO_HITO`. O sea: hoy, un cambio de prioridad o de tipo de sistema (ocurra solo
o junto con otra cosa) nunca aparece en el chat principal del ticket, en ninguno de los dos
formularios.

## What Changes

- **`DET_RECLAMOS_CLIENTES`**: se agrega la columna `TIPO_HITO VARCHAR(30)` (nullable). Reemplaza
  tanto la heurística de comparar `COD_USUARIO_DESTINO` entre filas consecutivas (frágil: varias
  filas de la misma acción comparten el mismo destino nuevo) como el chequeo de prefijo de texto
  sobre `MENSAJE` (frágil por otro motivo: clasifica contenido pensado para mostrarse al usuario,
  no para ser parseado, y duplica ese contrato como texto libre entre dos procedures sin validación
  cruzada). Con la columna, quien genera el hito (`PROC_INS_MEN_TICKET_PORTAL`) declara
  explícitamente su tipo, y quien arma el timeline (`PROC_GET_HITOS_TICKET_PORTAL`) lo lee directo,
  sin inferir nada.
- `PROC_INS_MEN_TICKET_PORTAL`: graba `TIPO_HITO = 'CAMBIO_PRIORIDAD'` / `'CAMBIO_TIPO_SISTEMA'` en
  los hitos sintéticos que ya genera para esos cambios, y agrega un hito sintético nuevo con
  `TIPO_HITO = 'ASIGNACION'` cuando el responsable del ticket cambia realmente (comparado contra el
  destino previo, no contra el parámetro de entrada). No aplica cuando `P_ES_COTIZACION_INTERNA = 1`
  (ahí `P_COD_USUARIO_DESTINO` es el destinatario de la cotización, no una reasignación del ticket).
- `PROC_GET_HITOS_TICKET_PORTAL`: cuando `D.TIPO_HITO` no es nulo, lo usa directo como `TIPO_HITO`
  de salida (y `ES_HITO_SISTEMA = 1`); se elimina toda comparación de `COD_USUARIO_DESTINO` entre
  filas y todo `MENSAJE STARTING WITH`. La detección de `CAMBIO_ESTADO` no cambia (ya se basaba en
  la transición real de `ESTADO_RECLAMO`, no en texto).
- Sin cambio de firma en ningún procedure: mismos parámetros de entrada y columnas de salida en
  ambos.
- **`construirElementosHito`** (JS de `FORM_SCRIPTS`, en `abm/detalleTicket` y
  `abm/detalleTicketInterno`): reemplaza la lista hardcodeada
  `hito.TIPO_HITO === 'ASIGNACION' || hito.TIPO_HITO === 'CAMBIO_ESTADO'` por
  `hito.ES_HITO_SISTEMA === 1`, el mismo flag que ya usa correctamente `cargarHistorial` para el
  panel lateral. Así el hilo principal muestra los 4 tipos de hito de sistema (incluidos
  `CAMBIO_PRIORIDAD`/`CAMBIO_TIPO_SISTEMA`, invisibles hoy) sin mantener una segunda lista a mano que
  se puede desincronizar de nuevo con cualquier tipo de hito futuro.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/clasificacion-hitos-timeline`: cómo se clasifica cada evento del timeline
  de un ticket (`TIPO_HITO`/`TEXTO_HITO`) cuando varios cambios (prioridad, tipo de sistema,
  reasignación, mensaje) ocurren en una misma acción.

### Modified Capabilities
(ninguna: no hay spec previa de este mecanismo en `openspec/specs/`)

## Impact

- **Código/BD**:
  - `DET_RECLAMOS_CLIENTES` (tabla Firebird) — `ALTER TABLE ADD TIPO_HITO VARCHAR(30)`, aditivo y
    nullable (no rompe ninguna fila existente ni ninguna de las ~90 procedures que ya leen/escriben
    esta tabla — ver Impact más abajo sobre esas procedures). Script en
    `db-scripts/detalleTicketInterno/pendientes/`.
  - `PROC_INS_MEN_TICKET_PORTAL` (procedure Firebird) — script en
    `db-scripts/detalleTicketInterno/pendientes/`.
  - `PROC_GET_HITOS_TICKET_PORTAL` (procedure Firebird) — script en
    `db-scripts/detalleTicketInterno/pendientes/`.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` — edición directa
    del evento existente (`construirElementosHito`), ambos formularios ya tomados en esta instancia.
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` — ídem, mismo cambio.
- **Tools MCP**: ninguna para los procedures/tabla (vía `db-scripts/` + `firebird-desarrollo`). Para
  el JS: edición directa del `.js` existente (no `crear_evento_formulario`, es código de un evento ya
  existente — ver "Escritura sobre el VFS" en `CLAUDE.md`), seguida de `compilar_y_previsualizar` en
  cada formulario.
- **Dependencias**: ninguna nueva.
- **Consumidores afectados** (vía `JKMT_DONDE_SE_USA`, riesgo MEDIO en todos — misma firma, solo
  cambia lógica interna):
  - `abm/detalleTicket` (`FORM_ONLOAD`, `FORM_SCRIPTS`) — usa ambos procedures.
  - `abm/detalleTicketInterno` (`FORM_ONLOAD`, `FORM_SCRIPTS`) — usa ambos procedures; es donde se
    originó el caso 74824 y donde se ubican los scripts de este change.
  - `abm/pruebaAdjuntos` (`FORM_SCRIPTS`) — usa ambos procedures; formulario de prueba, impacto bajo
    en la práctica.
- **Otras ~90 procedures que leen/escriben `DET_RECLAMOS_CLIENTES`** (ventas, prospectos, sepelios,
  dashboards, etc. — ver `get_dependencies`): ninguna queda afectada porque todas declaran su propio
  `RETURNS`/columnas de INSERT explícitas, no `SELECT *` contra la tabla; una columna nueva nullable
  no cambia su comportamiento. Riesgo BAJO (agregar columna, no quitar/renombrar/cambiar tipo).
