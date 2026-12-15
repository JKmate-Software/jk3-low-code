**Tarea JKmate:** #6430 -- Unificar paneles laterales en misTareas/detalleTicket: Otras tareas + nuevo panel Agenda/planificación

## Why

El panel "Otras tareas del ticket" de `abm/misTareas` no sigue el mismo lenguaje visual que los
paneles laterales de `abm/detalleTicketInterno` (ej. "Historial / trazabilidad"), lo que genera
inconsistencia entre pantallas que muestran información relacionada de un mismo ticket/tarea.
Además, el panel "Agenda / planificación" hoy solo existe en `abm/detalleTicketInterno`: no está
disponible en `abm/detalleTicket` (vista del cliente) ni en `abm/misTareas` (vista del
desarrollador), a pesar de que ambas pantallas necesitan ver las agendas asociadas a su propio
contexto (ticket vs. tarea de desarrollo JK3). Por último, el indicador de persona usado en el
panel de agenda (punto rojo/verde) no es consistente con el patrón de avatar + iniciales ya
validado y documentado para `dashboardTicketsInterno`.

## What Changes

- Adaptar el panel "Otras tareas del ticket" del modal de detalle de tarea en `abm/misTareas` para
  que use el mismo formato visual (tipografía, espaciado, bordes, header) que los paneles de la
  derecha de `abm/detalleTicketInterno`, agregando un icono propio en el encabezado y alineando a
  la derecha el mensaje de estado vacío.
- Crear un componente nuevo "Agenda / planificación" en `abm/detalleTicket`, clonado del que ya
  existe en `abm/detalleTicketInterno`, que solo liste (y cuente) las agendas sin
  `COD_ASIGNACION_JK3` cargado.
- Crear un componente nuevo "Agenda / planificación" en `abm/misTareas` que solo liste (y cuente)
  las agendas con `COD_ASIGNACION_JK3` cargado.
- En los tres componentes de "Agenda / planificación" (el existente en `detalleTicketInterno` y los
  dos nuevos), reemplazar el indicador circular rojo/verde de cada persona por un avatar con sus
  iniciales y el color de perfil de fondo, siguiendo el mismo patrón ya implementado y documentado
  para `dashboardTicketsInterno` (función `getIniciales`, color `COLOR_PERFIL_JK` con fallback
  `#3B82F6`).

## Capabilities

### New Capabilities
- `misTareas/panel-otras-tareas-estilo-consistente`: estilo del panel "Otras tareas del ticket" en
  el modal de detalle de `abm/misTareas`, alineado al de los paneles laterales de
  `detalleTicketInterno`.
- `misTareas/panel-agenda-planificacion-tarea`: nuevo panel "Agenda / planificación" en
  `abm/misTareas`, filtrado por agendas con `COD_ASIGNACION_JK3` cargado.
- `detalle_ticket/panel-agenda-planificacion-ticket`: nuevo panel "Agenda / planificación" en
  `abm/detalleTicket`, filtrado por agendas sin `COD_ASIGNACION_JK3` cargado.
- `detalle_ticket_interno/avatar-iniciales-panel-agenda`: el panel "Agenda / planificación" ya
  existente en `abm/detalleTicketInterno` (función `cargarInformacionAgenda`, `#agenda-lista`)
  pasa a mostrar avatar+iniciales por persona en vez del indicador circular rojo/verde. No hay spec
  archivado previo de este panel, así que se documenta como capability nueva en vez de un delta
  sobre una capability inexistente.

### Modified Capabilities
- (ninguna)

## Impact

- **Código/formularios afectados**:
  - `JK3-ADA/Forms/170421183-misTareas/` -- panel "Otras tareas del ticket" (modal de detalle) +
    nuevo panel "Agenda / planificación".
  - `JK3-ADA/Forms/170421168-detalleTicket/` -- nuevo panel "Agenda / planificación".
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/` -- componente de agenda existente
    (`cargarInformacionAgenda` / `#agenda-lista`, en `eventos/170421176-FORM_SCRIPTS.js`): se
    reemplaza el indicador rojo/verde por avatar+iniciales. Sirve como base para clonar el
    componente a los otros dos formularios.
- **Tools MCP para el cambio estructural**: `crear_control`/`modificar_control` para los nuevos
  paneles y sus contenedores en `misTareas` y `detalleTicket`; `crear_evento_control`/edición
  directa de `.js` existente para la lógica de carga/filtrado/avatar; `compilar_y_previsualizar`
  después de cada tanda de cambios estructurales.
- **Cambios de BD**: sin cambios de esquema -- el filtrado usa la columna `COD_ASIGNACION_JK3` que
  ya existe en el origen de datos de agenda consumido por los tres formularios.
- **Dependencias nuevas**: ninguna identificada hasta el momento; si al implementar aparece un
  webservice/browser de agenda no linkeado en `dependencias/dependencias.json` de `misTareas` o
  `detalleTicket`, se detecta y confirma en esa etapa, no en esta propuesta.
- **Referencia de patrón avatar+iniciales**: `dashboardTicketsInterno` (spec existente
  `dashboardTicketsInterno/avatar-iniciales-pendientes-responsable`, función `getIniciales` en
  `eventos/170421174-FORM_SCRIPTS.js`) -- confirmado como la referencia correcta en lugar de
  `dashboardDesarrollo`, que también implementa un patrón de avatar propio pero no es el que
  menciona el brief original de la tarea.
