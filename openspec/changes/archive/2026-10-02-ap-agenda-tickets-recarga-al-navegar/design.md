# Design

## Context

`FORM_SCRIPTS` (`eventos/170421186-FORM_SCRIPTS.js`) carga FullCalendar **v4** servido local por la
instancia (`/fullcalendar/core`, `daygrid`, `interaction`, `timegrid`, `locales-all`), porque la
plantilla del portal de tickets (`COD_PLANTILLA_JK3 170424`) no lo trae. Hoy:

```
cargarEventos()  ──▶ obtenerRangoFechas() (calendar.view.activeStart/activeEnd-1)
                 ──▶ WebserviceJKMT.Ejecutar(PROC_GET_EVTOS_X_USUARIO | _X_USU_CLIENTE)
                 ──▶ pintarEventos(): removeAllEvents() + addEventSource(array)

disparadores: carga inicial · GRIDAGENDAS_SELECCIONFILA · grabar · finalizar
              datesSet ✗  (opción v5, ignorada por v4 → prev/next/changeView no recargan)
```

Además, `removeAllEvents()` borra eventos pero no fuentes: cada `addEventSource` deja una fuente más
registrada. El título `#dia_actual` solo se actualiza en los handlers de `linkAnterior`/`linkSiguiente`.

## Goals / Non-Goals

**Goals:**
- Que FullCalendar sea quien dispare la carga cada vez que cambia el rango, sin depender de callbacks
  propios por cada botón.
- Descartar respuestas de rangos viejos.

**Non-Goals:**
- Migrar a FullCalendar v5/v6 (la v4 local es la misma que usa `agendaEvento`, plantilla clásica).
- Tocar SPs, el modal de eventos, asistentes o la grilla `GRIDAGENDAS`.
- Revisar si `agendaEvento` tiene el mismo bug (no está montado en esta instancia).

## Decisions

### 1. Fuente de eventos como función (`events: function(fetchInfo, successCallback, failureCallback)`)

La opción `events` del constructor pasa a ser una función que arma el rango con
`fetchInfo.start` / `fetchInfo.end` − 1 día (`moment(...).format('YYYY-MM-DD')`, mismo criterio que hoy:
`end` es exclusivo) y llama a `PROC_GET_EVTOS_X_USU_CLIENTE` o `PROC_GET_EVTOS_X_USUARIO` según
`_es_cliente`. El mapeo de cada fila a evento (título con `#COD_RECLAMO`, nombre de agenda, color por
`REALIZADO`/`TICKET_FINALIZADO`/`COLOR`, `extendedProps`) se conserva tal cual, como función pura que
devuelve el array para `successCallback`. Sin agenda seleccionada (interno), `successCallback([])` sin
invocar el webservice. En error: `BSAlert(...)` + `failureCallback(error)`.

FullCalendar v4 llama a esa función al render y cada vez que cambia el rango (prev/next/changeView), y
descarta los resultados de pedidos que ya no corresponden al rango vigente (cumple el requirement de
"solo los eventos del rango vigente" sin código propio).

- *Alternativa A — renombrar `datesSet` → `datesRender`*: una línea, pero mantiene
  `removeAllEvents`/`addEventSource` (fuentes acumuladas) y deja la condición de carrera en clics
  rápidos. Descartada.

### 2. Recargas explícitas vía `calendar.refetchEvents()`

`cargarEventos()` pasa a ser `calendar.refetchEvents()`; se sigue exponiendo como
`window.cargarEventos` para que `GRIDAGENDAS_SELECCIONFILA` (compilado aparte, no se toca) siga
funcionando. Los llamados existentes (identidad resuelta, grabar, finalizar) quedan igual.

Orden de carga: el primer fetch automático ocurre en `calendar.render()`, antes de que
`PROC_GET_CLIENTES_USUARIO` resuelva `_es_cliente`; con `_es_cliente = false` y sin agenda devuelve
`[]` sin pedir nada, y el `cargarEventos()` posterior a resolver la identidad hace el fetch real.
Mismo comportamiento que hoy.

### 3. Título con `datesRender` (callback v4)

`datesRender: function(info)` actualiza `#dia_actual` según `info.view.type`: `timeGridDay` →
`moment(info.view.currentStart).format('dddd D [de] MMMM [de] YYYY')`; resto →
`format('MMMM YYYY')` sobre `currentStart`. Se quita la actualización manual de los handlers de
flechas (quedan solo con `e.preventDefault()` + `calendar.prev()/next()`). Se usa `currentStart` (no
`calendar.getDate()`) para que en Semanal el título sea el del primer día de la semana visible,
coherente con lo que ve el usuario. **Decisión de formato por defecto, a confirmar por el
desarrollador** en la verificación (afecta solo el texto del título).

## Risks / Trade-offs

- [La v4 local podría no ser exactamente v4 o tener otra firma de `events`/`datesRender`] → verificar
  en Chrome (`FullCalendar.version`) antes de dar por cerrada la tanda; si no es 4.x, parar y revisar
  el enfoque con el desarrollador.
- [Semanal que cruza meses: título "septiembre 2026" para 28/9–4/10] → es el comportamiento actual con
  `currentStart`; aceptado.
- [`refetchEvents()` antes de `render()`] → no ocurre: todos los llamados son posteriores al
  `calendar.render()`.
