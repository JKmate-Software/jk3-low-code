**Tarea JKmate:** #6508 -- Preseleccionar GRIDAGENDAS y ajustar layout col-12 para desarrollador no-cliente en agendaEventoTickets

## Why

En `abm/agendaEventoTickets`, cuando un operador interno no es el "propio" caso ya contemplado
(`_usuario.DE_CREAR = 1` y `_usuario.PROPIO = 0`, ej. un coordinador viendo agendas ajenas), hoy no
hay ninguna lógica que preseleccione su agenda ni que simplifique el layout: ve el panel de agendas
completo sin preselección útil. Además existe un bug ya presente en el caso cliente
(`_usuario.DE_CREAR = 0`): al ocultar `#panelAgendas` para ese usuario, el calendario no se expande
al ancho completo porque el código amplía `#CONTROL_CALENDARIO_MODAL` (un control interno de
FullCalendar) en lugar de `PANEL - #panelCalendarioAgenda` (el panel visible real), dejando un hueco
vacío donde estaba `#panelAgendas`.

## What Changes

- Para `_usuario.DE_CREAR == 1 && _usuario.PROPIO == 0`: preseleccionar en `GRIDAGENDAS` la fila del
  usuario actual (reutilizando `agendaPorCodUsuario`/`seleccionarFilaPorCampo`, mismo mecanismo que ya
  usa `intentarAplicarAgendaInicial` para responsable de ticket/desarrollador de tarea), ocultar
  `PANEL - #panelAgendas` y expandir `PANEL - #panelCalendarioAgenda` a `col-12`.
- Corregir el caso cliente existente (`_es_cliente`) para que el ancho completo se aplique sobre el
  control real `PANEL - #panelCalendarioAgenda` en lugar de `#CONTROL_CALENDARIO_MODAL`.
- Unificar ambos casos (cliente y operador no-propio) en una misma lógica de "ocultar panelAgendas +
  `col-12` en panelCalendarioAgenda" para no duplicar el bug a futuro.

## Capabilities

### New Capabilities
- `agendaEventoTickets/panel-agendas-oculto-ancho-completo`: cuándo se oculta `#panelAgendas` y se
  expande `#panelCalendarioAgenda` a `col-12` (casos cliente y operador interno no-propio), y la
  preselección de `GRIDAGENDAS` con el usuario actual para el caso operador no-propio.

### Modified Capabilities
(ninguna -- el comportamiento de `_es_cliente` que se corrige no está documentado en ningún spec
existente; los specs de `panel-unificado-calendario` y `precarga-automatica-segun-origen` no
describen la lógica de ocultamiento de `#panelAgendas` ni sus anchos resultantes.)

## Impact

- Código/formulario afectado: `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`,
  función `iniciarAgendaEventoTickets` (bloque `_es_cliente`, líneas ~780-794).
- Tools MCP: ninguna -- es edición directa de un evento `.js` ya existente (permitido sin tools de
  estructura), seguida de `compilar_y_previsualizar` obligatorio.
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas: ninguna -- reutiliza `agendaPorCodUsuario`/`seleccionarFilaPorCampo`, ya
  presentes en el mismo archivo.
