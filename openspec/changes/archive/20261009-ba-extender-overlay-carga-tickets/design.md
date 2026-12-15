## Context

Ver `proposal.md` - Why. El contrato de `mostrarSpinnerCarga(selectorContenedor)` /
`ocultarSpinnerCarga(selectorContenedor)` ya existe en `JK3-ADA/Plantillas/Portal de
Tickets/plantilla.js` (change `ba-tickets-loading-component-performance`): resuelve internamente si
el contenedor es una grilla (usa el loader "caballo", `#spinner-grilla`) o no (loader de puntos,
`#spinner`), agrega `position:relative` si hace falta, y para grillas bloquea el scroll horizontal
mientras carga. Este change solo identifica los componentes on-load de los 4 formularios restantes
e invoca esas funciones ya existentes -- no se tocó `plantilla.js`/`plantilla.html`/`plantilla.css`.

Mapeo real verificado contra los eventos ya montados:
- `dashboardDesarrollo` (`170421184-FORM_ONLOAD`): 6 llamadas, cada una pinta un panel `HTMLBOX_*`
  propio (`#HTMLBOX_STATS_HOY`, `#HTMLBOX_RECONOCIMIENTO_SEMANA`, `#HTMLBOX_TENDENCIA_7D`,
  `#HTMLBOX_TIEMPO_RESOLUCION`, `#HTMLBOX_SALUD_BACKLOG`, `#HTMLBOX_CALIDAD`) -- ninguna es grilla.
- `detalleTicket`/`detalleTicketInterno`: ambos comparten el mismo set de funciones
  (`recargarMensajes`, `recargarInfoTicket`, `recargarPresupuesto`, `recargarInformacionAgenda`,
  duplicadas entre formularios por no existir un módulo JS compartido entre formularios Low-Code en
  este proyecto -- ver convención ya documentada en `plantilla.js`). `detalleTicketInterno` además
  tiene `recargarTareas()` (grilla `GRID_TAREAS`, wrapper `#_GRID_GRID_TAREAS`), que no existe en
  `detalleTicket`.
- `agendaEventoTickets`: el calendario (FullCalendar) usa `obtenerEventos()` como su fuente de
  eventos (`events: obtenerEventos` en la config de `FullCalendar.Calendar`), invocada en el render
  inicial y en cada cambio de rango visible -- no es un `WebserviceJKMT.Ejecutar` suelto en el
  onLoad, sino un callback registrado. La grilla de agendas (`GRIDAGENDAS`, wrapper
  `#_GRID_GRIDAGENDAS`) se carga aparte vía `cargarAgendasDeCrear()`.
- `dashboardTicketsCliente`: sin cambios -- ver proposal.md, el único componente sin overlay
  (`getDashPresupuestoCliente`) pinta sobre un panel ya eliminado del DOM.

## Goals / Non-Goals

**Goals:**
- Integrar `mostrarSpinnerCarga`/`ocultarSpinnerCarga` en cada componente on-load identificado de
  los 4 formularios, sin tocar la Plantilla compartida.
- Mantener el mismo patrón ya validado: mostrar antes de la llamada, ocultar en el callback de
  éxito Y en el de error, sin contador compartido entre componentes del mismo formulario.
- Para el calendario de `agendaEventoTickets`, cubrir también las recargas por navegación de
  mes/vista (no solo la carga inicial), dado que `obtenerEventos()` es la fuente de eventos de
  FullCalendar y se re-invoca en cada cambio de rango.

**Non-Goals:**
- Agregar overlay al panel de información del ticket en `detalleTicket`/`detalleTicketInterno`:
  sus controles (título + 3 badges) no comparten contenedor propio en el DOM actual, y agregar uno
  requeriría `crear_control`/reestructurar el layout -- fuera de alcance (solo edición de eventos JS
  ya existentes, ver tasks.md).
- Limpiar el código huérfano de `dashboardTicketsCliente` (`getDashPresupuestoCliente`/
  `cargarPresupuestoCliente`, que pinta sobre un panel ya eliminado) -- no es parte del pedido de
  esta tarea (overlay de carga), es una deuda técnica separada.
- Tocar `plantilla.js`/`plantilla.html`/`plantilla.css` de "Portal de Tickets": el contrato ya
  existe y cubre ambos casos (puntos/caballo) sin cambios.

## Decisions

**1. El calendario de `agendaEventoTickets` usa `obtenerEventos()` como punto de integración, no
el `FORM_ONLOAD`**
`FORM_ONLOAD` de este formulario está vacío a propósito (ver comentario existente en el archivo):
la inicialización del calendario vive en `FORM_SCRIPTS` dentro de un gate que espera a que
FullCalendar exista. `obtenerEventos(fetchInfo, successCallback, failureCallback)` es la función
`events` de FullCalendar v4 -- la llama el propio calendario tanto en el render inicial como en
cada cambio de rango visible (prev/next/changeView). Mostrar/ocultar el overlay ahí (en vez de en
el `FORM_ONLOAD`, que no dispara el webservice directamente) cubre ambos casos con un solo punto de
integración, incluyendo la rama sin agenda seleccionada (`!window._cod_agenda_seleccionada`), que
resuelve sin llamar al webservice y por eso también debe ocultar el overlay ahí mismo.

**2. Sin overlay en el panel de información del ticket (`detalleTicket`/`detalleTicketInterno`)**
Alternativa considerada: agregar un wrapper nuevo alrededor del título + 3 badges para poder
acotar el overlay. Se descarta en este change porque requiere una modificación estructural
(`crear_control` + reordenar controles existentes dentro de ese wrapper), que excede el alcance de
la tarea tal como está definida (edición de eventos JS ya existentes). Queda documentado como
Non-Goal explícito en la spec de cada formulario, no como una omisión silenciosa.

## Risks / Trade-offs

- [El overlay clonado dentro de `#calendar` podría quedar atrapado por un re-render completo de
  FullCalendar antes de que `ocultarSpinnerCarga()` lo remueva, dejando un `.spinner-carga-overlay`
  huérfano en el DOM] → Mitigación: `ocultarSpinnerCarga()` se invoca siempre en el mismo callback
  que recibe la respuesta (éxito o error) antes de que FullCalendar vuelva a pintar, y
  `mostrarSpinnerCarga()` ya remueve cualquier overlay previo del mismo contenedor
  (`$contenedor.children(".spinner-carga-overlay").remove()`) antes de clonar uno nuevo.
- [4 formularios tocados en el mismo change, varios compartiendo funciones casi idénticas
  (`detalleTicket`/`detalleTicketInterno`) aumenta el riesgo de aplicar el overlay en uno y
  olvidarlo en el otro] → Mitigación: se verificó explícitamente cada función duplicada en ambos
  formularios por separado (ver specs), no se asumió paridad automática.

## Migration Plan

No aplica -- no hay migración de datos ni cambios de esquema. El rollout fue edición directa de los
eventos JS ya existentes de los 4 formularios, seguido de `compilar_y_previsualizar` por cada uno
(los 4 devolvieron `exitoso: true`).
