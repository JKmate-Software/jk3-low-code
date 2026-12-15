**Tarea JKmate:** #6518 -- Mejoras UX modal detalle de tarea - abm/misTareas

## Why

El modal de detalle de tarea de `abm/misTareas` acumuló paneles (comentarios, chat, agenda,
planificación, acciones, otras tareas del ticket) sin una revisión de consistencia visual ni de
comportamiento entre ellos, generando una experiencia confusa: un panel de comentarios redundante
con el chat, un flujo de adjuntos incómodo con un bug de validación, inconsistencia en cómo se
muestra el usuario según el panel, loaders fuera del estándar visual del resto de la plataforma, y
varios detalles estéticos menores. Se resuelve ahora como parte de la tarea de desarrollador #6518.

## What Changes

- El panel de "comentario" deja de existir como panel independiente; escribir/ver comentarios se
  hace desde la sección de chat.
- Se puede adjuntar un archivo sin escribir texto; si se intenta enviar sin texto y sin adjunto, se
  muestra un `BSNotify()` de validación en vez de dejar enviar vacío.
- La carga de adjuntos se mueve a un modal separado (patrón de `detalleTicket`), con contador de
  adjuntos replicado en el botón "adjuntar" del modal principal.
- Se corrige el espaciado superior del botón "derivar a otro desarrollador" en el panel de
  acciones.
- El procedure `GET_HORARIOS_ASIGNACION` (panel Planificación) agrega el fallback
  `COALESCE(NOMBRE, ALIAS)` que ya usan los demás procedures del modal (chat, otras tareas del
  ticket, agenda), para que el panel de Planificación deje de mostrar solo alias.
- El botón "ver más" cambia a un estilo más minimalista (solo estético, misma funcionalidad).
- El título del modal destaca visualmente el ID de la tarea (negrita).
- El `.modal-content` del modal de detalle agrega un borde de color según la prioridad de la
  tarea, reutilizando la paleta de colores por prioridad ya existente en el sistema.
- Los paneles de Agenda y Planificación muestran el mensaje de "sin agendas" cuando la lista llega
  vacía, igual que `detalleTicket`/`detalleTicketInterno`.
- Todos los loaders del modal de detalle de tarea pasan a usar los "dots" de carga del dashboard
  principal / `misTicketsInterno`, en vez del spinner anterior.

## Capabilities

### New Capabilities

- `misTareas/chat-unificado-comentarios-detalle`: el panel de comentarios se integra a la sección
  de chat del modal de detalle de tarea; deja de existir como panel separado.
- `misTareas/adjuntar-sin-texto-chat-detalle`: permite adjuntar un archivo desde el chat sin texto
  obligatorio, y valida con `BSNotify()` cuando no hay ni texto ni adjunto.
- `misTareas/modal-adjuntos-detalle-tarea`: mueve la carga de adjuntos a un modal separado (patrón
  `detalleTicket`) con contador de adjuntos sincronizado en el botón "adjuntar" del modal
  principal.
- `misTareas/espaciado-boton-derivar-detalle`: corrige el espaciado superior del botón "derivar a
  otro desarrollador" en el panel de acciones.
- `misTareas/nombre-alias-planificacion-detalle`: el panel de Planificación muestra el nombre del
  usuario con fallback a alias, igual que el resto de los paneles del modal.
- `misTareas/estilo-boton-ver-mas-detalle`: estilo minimalista del botón "ver más", sin cambiar su
  comportamiento de expandir/colapsar.
- `misTareas/titulo-destacado-id-modal-detalle`: el título del modal de detalle destaca el ID de
  la tarea.
- `misTareas/borde-color-prioridad-modal-detalle`: borde de color en `.modal-content` según la
  prioridad de la tarea.
- `misTareas/estado-vacio-agenda-planificacion-detalle`: mensaje de "sin agendas" cuando Agenda o
  Planificación llegan vacíos.
- `misTareas/loaders-dots-modal-detalle`: reemplazo de spinners por los "dots" de carga estándar
  en todos los componentes del modal de detalle de tarea.

### Modified Capabilities

(ninguna — se revisaron las capabilities existentes de `misTareas` y ninguna cubre estos
requisitos; no hay solapamiento con specs ya archivadas del formulario)

## Impact

- **Código/formulario afectado**: `abm/misTareas` (carpeta `170421183-misTareas`). Componente:
  modal de detalle de tarea (`verDetalleTarea`, panel de solo lectura `CONTROL_FORM_17042392`) y
  sus paneles de chat/comentarios, agenda, planificación, acciones, y "otras tareas del ticket";
  clase `.modal-content` del modal principal.
- **Tools MCP para el cambio estructural**: `modificar_control`/`crear_control` para el nuevo modal
  de adjuntos y ajustes de layout; edición directa de los `.js` existentes en `eventos/` para la
  lógica de validación, loaders y estilos (son eventos ya existentes, no nuevos) — seguir el
  protocolo de `compilar_y_previsualizar` después de cualquier cambio estructural.
- **Cambios de BD**: modificar el procedure `GET_HORARIOS_ASIGNACION` (ya existente, usado por el
  webservice `GET_HORARIOS_ASIGNACION`) para agregar `COALESCE(H_USUARIO.NOMBRE, H_USUARIO.ALIAS)`
  en vez de devolver solo `ALIAS_USUARIO` — ver `db-scripts/misTareas/pendientes/`. Los demás
  procedures del modal (`PROC_GET_MENSAJES_ASIGNACION`, `PROC_GET_TAREAS_ASOCIADAS`,
  `PROC_GET_AGENDAS_TICKET_ADMIN`) ya aplican el fallback nombre→alias, no requieren cambio.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — todos los webservices
  tocados (`GET_HORARIOS_ASIGNACION`, `PROC_GET_MENSAJES_ASIGNACION`,
  `PROC_INSERT_MENSAJES_ASIGNACION`, `GET_ARCHIVO_ASIGNACION`, `SET_ARCHIVO_ASIGNACION`,
  `PROC_DEL_ARCHIVO_ASIGNACION`) ya están linkeados al formulario.
- **Impacto en consumidores de `GET_HORARIOS_ASIGNACION`** (medido con `JKMT_DONDE_SE_USA`):
  - `abm/control_horarios_desarrolladores` (riesgo BAJO): usa el webservice en `FORM_SCRIPTS`; solo
    cambia la lógica interna del campo `ALIAS_USUARIO`, misma firma (parámetros y campos de salida
    iguales).
  - `abm/panel_desarrolladores` (riesgo BAJO): mismo caso, uso en `FORM_SCRIPTS`.
  - `abm/misTareas` (riesgo BAJO): es el propio formulario del change, usado en `FORM_ONLOAD` y
    `FORM_SCRIPTS`.
  No se agrega, quita ni renombra ningún parámetro o campo de salida — solo se envuelve
  `ALIAS_USUARIO` en un `COALESCE(NOMBRE, ALIAS)`, por lo que el riesgo es BAJO en los tres
  consumidores.
