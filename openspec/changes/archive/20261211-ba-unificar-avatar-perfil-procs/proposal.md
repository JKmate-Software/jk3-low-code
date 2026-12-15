**Tarea JKmate:** #7181 -- Unificar avatar de usuario (imagen + color + iniciales) en procs con COLOR_PERFIL_JK

## Why

Varios procedimientos que devuelven `COLOR_PERFIL_JK` para pintar avatares (círculo de color +
iniciales) no devuelven la foto de perfil del usuario (`USUARIOS.FOTO_USUARIO`), a pesar de que
`construirAvatarUsuario(tamano, fondo, nombreUsuario)` -- ya agregada a la Plantilla "Portal de
Tickets" (`plantilla.js`) por el change archivado `ba-avatar-usuario-unificado-plantilla` -- sabe
priorizar imagen sobre color+iniciales si se le pasa una URL en `fondo`. El resultado hoy es
inconsistente: `abm/perfil_usuario_tickets` ya muestra la foto real del usuario (vía
`PROC_GET_PERFIL_USUARIO_ACTUAL`, que sí devuelve `FOTO_USUARIO`), pero el resto de las pantallas
que identifican usuarios por su color de perfil (chat de tickets, tareas, agendas, dashboards)
siguen mostrando solo el círculo de color, aunque esos mismos usuarios tengan una foto cargada.

## What Changes

- Auditoría de los 15 procedures candidatos (búsqueda de texto por `COLOR_PERFIL_JK` en
  `RDB$PROCEDURE_SOURCE`) para confirmar cuáles lo exponen realmente como columna de salida: 11 de
  15 lo hacen. De esos 11:
  - `PROC_GET_PERFIL_USUARIO_ACTUAL` **ya devuelve `FOTO_USUARIO`** (capability
    `perfil_usuario_tickets/avatar-foto-o-iniciales-perfil`, ya implementada) -- se excluye de este
    change, no requiere cambios.
  - `PRV_ASIG_COLOR_PERFIL_JK` se excluye del alcance: no es un procedure de visualización de
    avatar, es un generador interno de un color nuevo cuando el usuario todavía no tiene uno
    asignado (ver DDL: arma una paleta fija y elige el color menos usado). No tiene foto que
    devolver ni consumidor que la necesite.
  - Los **9 restantes** (`PROC_GET_HITOS_TICKET_PORTAL`, `PROC_GET_USUARIOS_COLOR_PERFIL`,
    `PROC_GET_USUARIO_JK3`, `PROC_GET_AGENDAS_TICKET_ADMIN`, `PROC_GET_DESARROLLADORES`,
    `PROC_GET_MENSAJES_ASIGNACION`, `PROC_GET_TAREAS_ASOCIADAS`, `PROC_GET_COLOR_PERFIL_USUARIO`,
    `PROC_GET_PEND_X_RESP`) agregan `FOTO_USUARIO VARCHAR(...)` (mismo campo que ya usa
    `PROC_GET_PERFIL_USUARIO_ACTUAL`, fuente `USUARIOS.FOTO_USUARIO`) como nueva columna de salida.
- Para cada JS consumidor real (detectado con `JKMT_DONDE_SE_USA`) de los 9 procedures
  modificados, actualizar la invocación a `construirAvatarUsuario`/equivalente local para pasar
  `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, cayendo a `COLOR_PERFIL_JK` + iniciales
  igual que hoy en caso contrario.
- `PROC_GET_USUARIO_JK3` y `PROC_GET_COLOR_PERFIL_USUARIO` no tienen consumidor JS detectado por
  `JKMT_DONDE_SE_USA` actualmente -- se les agrega el campo igual por consistencia del contrato,
  sin cambio de comportamiento observable asociado (no se declara capability para ellos).
- `abm/pruebaAdjuntos`: **auditado al implementar, NO APLICA** -- en este checkout ninguno de los 5
  procedures declarados como dependencia se invoca realmente desde ningún evento (están
  declarados en `dependencias.json` pero no wireados). Sin cambio de código asociado.

## Capabilities

### New Capabilities
- `agendaEventoTickets/avatar-foto-perfil-hitos-ticket`: **NO APLICA (auditado al implementar)** --
  el único uso de `PROC_GET_HITOS_TICKET_PORTAL` en `abm/agendaEventoTickets`
  (`eventos/170421186-FORM_SCRIPTS.js`) es para extraer `TEXTO_HITO` del primer mensaje de cliente
  y completar `descripcionTicket`, sin renderizar ningún avatar/color/iniciales. No existe pintado
  de hitos/mensajes en este formulario -- confirmado con el desarrollador, se descarta esta
  capability sin cambio de código asociado.
- `detalleTicket/avatar-foto-perfil-mensajes`: el chat de mensajes y el panel de agendas del
  detalle de ticket (cliente) priorizan la foto de perfil (`PROC_GET_HITOS_TICKET_PORTAL`,
  `PROC_GET_AGENDAS_TICKET_ADMIN`).
- `detalleTicketInterno/avatar-foto-perfil-mensajes`: el chat de mensajes y el panel de agendas del
  detalle de ticket interno priorizan la foto de perfil (`PROC_GET_HITOS_TICKET_PORTAL`,
  `PROC_GET_AGENDAS_TICKET_ADMIN`). **Auditado al implementar:** el "selector de usuarios por color"
  y las "tareas asociadas" no tienen pintado de avatar real en este formulario (ver nota en
  `tasks.md` 4.2/4.4) -- se descartan esos dos requisitos de la capability sin cambio de código
  asociado.
- `misTareas/avatar-foto-perfil-tareas`: las agendas, los mensajes de asignación y las tareas
  asociadas del tablero priorizan la foto de perfil (`PROC_GET_AGENDAS_TICKET_ADMIN`,
  `PROC_GET_MENSAJES_ASIGNACION`, `PROC_GET_TAREAS_ASOCIADAS`). **Auditado al implementar:** el
  "combo/selector de desarrollador" (`CONTROL_FORM_17042369`/`CONTROL_FORM_17042370`/
  `selDesDerivar`) son `<select>` nativos poblados por `DATASET` directo a `PROC_GET_DESARROLLADORES`,
  sin JS propio -- un `<option>` no puede mostrar imagen, se descarta ese requisito sin cambio de
  código asociado.
- `altaDesarrolladores/avatar-foto-perfil-desarrollador`: el listado de desarrolladores prioriza la
  foto de perfil (`PROC_GET_DESARROLLADORES`).
- `dashboardDetallexDesarrollador/avatar-foto-perfil-combo-desarrollador`: **NO APLICA (auditado al
  implementar)** -- `COMBO_DESARROLLADOR` es un `<select>` nativo poblado por `DATASET` directo a
  `PROC_GET_DESARROLLADORES`, sin JS de renderizado propio. Se descarta sin cambio de código
  asociado (mismo caso que el combo de `misTareas`).
- `Mensajes_Asignacion/avatar-foto-perfil-mensaje`: el listado de mensajes de asignación prioriza
  la foto de perfil (`PROC_GET_MENSAJES_ASIGNACION`).

### Modified Capabilities
- `dashboardTicketsInterno/avatar-iniciales-pendientes-responsable`: `pendientesPorResponsable(datos)`
  debe priorizar la foto de perfil del responsable (nueva columna `FOTO_USUARIO` de
  `PROC_GET_PEND_X_RESP`) sobre el círculo de color + iniciales actual, que pasa a ser el fallback.

## Impact

**Código/formularios afectados (ruta completa):**
- `JK3-ADA/Forms/170421150-agendaEventoTickets/eventos/` (evento `FORM_SCRIPTS`)
- `JK3-ADA/Forms/170421149-detalleTicket/eventos/` (eventos `FORM_ONLOAD`, `FORM_SCRIPTS`)
- `JK3-ADA/Forms/170421168-detalleTicketInterno/eventos/` (eventos `FORM_ONLOAD`, `FORM_SCRIPTS`)
- `JK3-ADA/Forms/<id>-misTareas/eventos/` (evento `FORM_SCRIPTS`, control `CONTROL_FORM_17042369`/`CONTROL_FORM_17042370`/`selDesDerivar`)
- `JK3-ADA/Forms/<id>-altaDesarrolladores/eventos/` (evento `FORM_SCRIPTS`)
- `JK3-ADA/Forms/<id>-dashboardDetallexDesarrollador/` (control `COMBO_DESARROLLADOR`)
- `JK3-ADA/Forms/<id>-Mensajes_Asignacion/eventos/` (evento `FORM_SCRIPTS`)
- `JK3-ADA/Forms/170421174-dashboardTicketsInterno/eventos/170421174-FORM_SCRIPTS.js` (función
  `pendientesPorResponsable`)
- `JK3-ADA/Forms/<id>-pruebaAdjuntos/eventos/` (formulario interno de prueba, sin capability
  propia, se actualiza por consistencia)
- Plantilla "Portal de Tickets" (`plantilla.js`, ya expone `construirAvatarUsuario` -- no requiere
  cambio de contrato, solo pasarle `FOTO_USUARIO` en vez de `COLOR_PERFIL_JK` donde corresponda)

Exactas rutas de carpeta/IDs de formulario a confirmar al implementar (checkout por desarrollador
-- ver `AGENTS.md` de cada formulario montado en esta instancia).

**Tools MCP para el cambio estructural:** ninguna estructural (controles/columnas de grilla) --
todo el cambio de JS es sobre eventos ya existentes (edición directa de los `.js` en `eventos/`,
según regla general del repo) más el agregado de una columna de salida a cada procedure, que no es
un cambio de estructura de formulario.

**Cambios de BD:** sí -- 9 `CREATE OR ALTER PROCEDURE` (agregar `FOTO_USUARIO` a la cláusula
`RETURNS` y a la proyección de la fuente `USUARIOS`/tabla equivalente de cada uno). Ningún cambio
de esquema de tabla (el campo `USUARIOS.FOTO_USUARIO` ya existe). Ver `tasks.md` para el detalle
por procedure y la ubicación pendiente de definir de cada script (procedures compartidos por
múltiples formularios).

**Dependencias nuevas a declarar en `dependencias.json`:** ninguna -- los webservices ya están
linkeados a sus formularios respectivos (son modificaciones de procedures existentes, no
creaciones).
