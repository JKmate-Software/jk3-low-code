**Tarea JKmate:** #7115 — Optimizar velocidad de limpieza de notificaciones en detalleTicket y detalleTicketInterno

## Why

Al entrar a un ticket (o recibir un mensaje de chat en vivo dentro de él) en `detalleTicket`/
`detalleTicketInterno`, el marcado automático de notificaciones como vistas hace 1 llamada que
trae **todas** las notificaciones del usuario (sin filtrar por ticket en el servidor) más **N**
llamadas secuenciales, una por notificación, para marcarlas. Con varias notificaciones pendientes
este encadenado tarda varios segundos antes de avisar por socket a otras pestañas/la campana real
(que vive en `plantilla.js`, fuera de estos dos formularios) que hay que refrescar el contador.
El comportamiento funcional ya es correcto; lo único a resolver es la demora.

## What Changes

- `PROC_LIST_NOTIF_MSJ_TICKET`: cuando se piden solo no vistas (rama `P_INCLUIR_VISTAS <> 1`), el
  filtro `P_COD_RECLAMO` ya existe en la firma pero hoy se ignora en esa rama — se agrega el mismo
  filtro `(:P_COD_RECLAMO IS NULL OR :P_COD_RECLAMO = 0 OR N.COD_RECLAMO = :P_COD_RECLAMO)` que ya
  tiene la rama `P_INCLUIR_VISTAS = 1`, para poder filtrar por ticket del lado del servidor en vez
  de traer todas las notificaciones del usuario y filtrar client-side.
- `PROC_MARCAR_VISTA_NOTIF_TICKET`: se agrega un parámetro opcional
  `P_COD_NOTIF_MENSAJE_TICKET_LISTA` (BLOB, lista de códigos separados por `;`) para marcar varias
  notificaciones como vistas en una sola invocación, en vez de una llamada por notificación. El
  parámetro existente `P_COD_NOTIF_MENSAJE_TICKET` se mantiene para no romper a los consumidores
  actuales que marcan de a una. **BREAKING** en el sentido de contrato (nuevo parámetro de
  entrada), no en el comportamiento de los consumidores existentes, que siguen funcionando sin
  cambios si no envían el parámetro nuevo.
- `170421168-detalleTicket` y `170421176-detalleTicketInterno` (evento `FORM_SCRIPTS.js`,
  funciones `autoMarcarNotificacionesPropiasDelTicket`/`autoMarcarVistaNotifCods`): se reescribe el
  flujo para pedir solo las notificaciones del ticket actual (server-side) y marcarlas todas en una
  única llamada batch, eliminando el loop recursivo de una llamada por notificación.
- Se descarta explícitamente un "optimistic update" de campana/badge en la UI: ninguno de los dos
  formularios tiene ese control (vive en `plantilla.js`, fuera de este alcance) — ver `design.md`
  para el detalle de esta decisión.

## Capabilities

Cambio puramente de rendimiento/implementación: el comportamiento funcional observable (qué
notificaciones se marcan como vistas, bajo qué condiciones, y qué recibe el usuario) no cambia —
ver "Fuera de alcance" y "Criterios de aceptación" de la tarea #7115. No se declara ninguna
capability nueva ni modificada; el change marca `skip_specs: true` en `.openspec.yaml`.

### New Capabilities

(ninguna)

### Modified Capabilities

(ninguna — ver nota arriba)

## Impact

**Código/formularios afectados:**
- `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` (funciones
  `autoMarcarNotificacionesPropiasDelTicket`, `autoMarcarVistaNotifCods`,
  `finalizarAutoMarcadoNotificaciones`).
- `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (mismas
  funciones, duplicadas).
- No se tocan `170421168-FORM_ONLOAD.js`/`170421176-FORM_ONLOAD.js` (los triggers que llaman a
  estas funciones no cambian).

**Tools MCP para el cambio estructural:** no se crean/modifican controles ni columnas de grilla —
el cambio es íntegramente dentro de JS de eventos ya existentes (se edita directo el `.js`, con
`compilar_y_previsualizar` después) y en los parámetros de los dos webservices.

**Cambios de BD:**
- `PROC_LIST_NOTIF_MSJ_TICKET` (modificación de lógica interna, misma firma — riesgo MEDIO salvo
  la excepción abajo).
- `PROC_MARCAR_VISTA_NOTIF_TICKET` (agregado de parámetro de entrada opcional — riesgo ALTO según
  la tabla de clasificación, aunque retrocompatible para quien no lo envíe).
- Ambos scripts se escriben en `db-scripts/detalleTicket/pendientes/` (ver `tasks.md`) a la espera
  de confirmación del desarrollador — el cambio toca dos SPs compartidos por más de un formulario,
  no una tabla puntual de un solo formulario, así que se ubican bajo `detalleTicket` por ser el
  formulario origen de la tarea; si el desarrollador prefiere otra ubicación, debe indicarlo.

**Consumidores existentes (`JKMT_DONDE_SE_USA`), a validar antes de aplicar:**

| Formulario | Webservice | Cambio que lo afecta | Riesgo |
|---|---|---|---|
| `abm/detalleTicket` | `PROC_LIST_NOTIF_MSJ_TICKET` | Pasa a filtrar por `P_COD_RECLAMO` en la rama de no-vistas (hoy se ignoraba) | MEDIO |
| `abm/detalleTicketInterno` | `PROC_LIST_NOTIF_MSJ_TICKET` | Ídem | MEDIO |
| `abm/notificaciones` | `PROC_LIST_NOTIF_MSJ_TICKET` | Ídem — **validar** qué envía esta pantalla en `P_COD_RECLAMO`/`P_INCLUIR_VISTAS`: si ya manda `0`/`NULL` (sentinel "todas"), sin cambio de comportamiento; si llegara a mandar un código de reclamo real sin querer ese filtro, empezaría a filtrar donde antes no lo hacía | MEDIO |
| `abm/pruebaAdjuntos` | `PROC_LIST_NOTIF_MSJ_TICKET` | Ídem | MEDIO |
| `abm/detalleTicket` | `PROC_MARCAR_VISTA_NOTIF_TICKET` | Sin cambio si sigue marcando de a una (parámetro nuevo es opcional) | BAJO |
| `abm/detalleTicketInterno` | `PROC_MARCAR_VISTA_NOTIF_TICKET` | Ídem | BAJO |
| `abm/notificaciones` | `PROC_MARCAR_VISTA_NOTIF_TICKET` | Ídem | BAJO |
| `abm/pruebaAdjuntos` | `PROC_MARCAR_VISTA_NOTIF_TICKET` | Ídem | BAJO |

`JKMT_DONDE_SE_USA` es búsqueda de texto sobre el código guardado (puede traer falsos positivos y
solo ve la última versión de cada evento) — tratarla como evidencia fuerte, no verdad absoluta.

**Dependencias:** `170421168-detalleTicket/dependencias/dependencias.json` **no** declara
`PROC_MARCAR_VISTA_NOTIF_TICKET` pese a que el JS ya lo invoca hoy (dependencia faltante
preexistente, no introducida por este change). Se deja anotado en `tasks.md` como hallazgo a
confirmar con el desarrollador antes de linkear — no se linkea de forma automática.
