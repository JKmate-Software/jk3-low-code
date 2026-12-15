**Tarea JKmate:** #6380 -- agendaEventoTickets: Ver ticket en ventana nueva, modo embebido (modoabm) y scroll vertical

## Why

En `abm/agendaEventoTickets`, el botón "Ver ticket" del modal de evento navega en la misma pestaña
(`window.location.href`), haciendo perder el contexto de la agenda (calendario, modal, filtros) cada
vez que un usuario interno consulta el ticket asociado a un evento. Además, la página del formulario
presenta un scroll vertical mínimo no deseado porque el panel "Agendas" puede crecer más alto que el
panel "Calendario", y el formulario no tiene forma de mostrarse en una vista reducida ("solo agendar")
cuando se embebe en un iframe de otra aplicación -- hoy siempre muestra topbar, sidebar, breadcrumb y
título completos, lo cual no tiene sentido en ese contexto embebido.

## What Changes

- El botón "Ver ticket" (`#btnVerTicket`) abre el detalle del ticket en una pestaña/ventana nueva
  (`window.open(..., '_blank')`) en vez de navegar en la pestaña actual.
- Se corrige el scroll vertical mínimo de la página: el alto de `#panelAgendas` (o el cálculo
  combinado de ambos paneles) se coordina con el alto disponible ya calculado para
  `#panelCalendarioAgenda`, de forma que la fila que contiene a ambos paneles nunca exceda el alto de
  la ventana.
- Se agrega una vista "solo agendar" para cuando el formulario se abre embebido (parámetro de URL
  `modoabm` distinto de `"0"`): se ocultan topbar, sidebar, breadcrumb y el título "Mi agenda",
  dejando visibles únicamente `#panelCalendarioAgenda` y `#panelAgendas`. En uso normal (sin el
  parámetro) no cambia nada.

## Capabilities

### New Capabilities
- `agendaEventoTickets/apertura-ticket-ventana-nueva`: el botón "Ver ticket" del modal de evento abre
  el detalle del ticket en una pestaña/ventana nueva, preservando el estado de la agenda.
- `agendaEventoTickets/vista-embebida-modoabm`: vista reducida del formulario (solo paneles Calendario
  y Agendas, sin topbar/sidebar/breadcrumb/título) cuando se abre con el parámetro de URL `modoabm`
  activo.

### Modified Capabilities
- `agendaEventoTickets/panel-unificado-calendario`: agrega el requisito de que la fila que contiene a
  `#panelCalendarioAgenda` y `#panelAgendas` no debe exceder el alto de la ventana (sin generar scroll
  de página), coordinando el alto de `#panelAgendas` con el cálculo de alto máximo disponible que ya
  usa el panel del calendario.

## Impact

- **Código/formulario afectado**: `abm/agendaEventoTickets` (`COD_PROCESO_SISTEMA_CONTROL`
  170421186) -- `eventos/170421186-FORM_SCRIPTS.js` (handler de `#btnVerTicket` líneas 409-414;
  `calcularAltoMaximoDisponible()`/`aplicarAlturasDisponibles()` desde línea ~61) y, si corresponde,
  `eventos/170421186-FORM_ONLOAD.js` (lectura de `modoabm` y ocultamiento de topbar/sidebar/breadcrumb/
  título). `form.html` (de solo lectura) no se edita a mano; el control Título JK3 "Mi agenda" se
  oculta por JS, no por estructura.
- **Tools MCP**: ninguna -- todo el trabajo cae en código de eventos ya existentes (editable
  directamente en `/eventos/`, según `AGENTS.md` del formulario), sin alta/baja de controles ni
  columnas de grilla. Requiere `compilar_y_previsualizar` al finalizar.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`. `api/cABMForm.js` (framework compartido que ya expone `modoabm`)
  no se modifica.
