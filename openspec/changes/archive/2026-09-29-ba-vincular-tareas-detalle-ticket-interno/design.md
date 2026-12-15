## Context

`detalleTicketInterno` (`170421176`) ya recarga `GRID_TAREAS` vía `recargarTareas()` →
`PROC_GET_TAREAS_ASOCIADAS(P_COD_RECLAMO)`, pero no tiene ningún control para vincular tareas
(confirmado revisando sus eventos: no hay botón ni modal de vinculación hoy).

`misTareas` (`170421183`) ya resuelve, en otro flujo, exactamente los dos building blocks que este
change necesita reusar:
- El modal de creación/edición de tarea `#modal-agregar-tarea`, cuyo botón dispara
  `guardarNuevaTarea()` (crear, vía `SET_ASIGNACION_JK3`) o `editarTarea()` (editar, vía
  `UDP_ASIGNACION_JK3`), según `agregandoTarea`/`editandoTarea`. El campo de ticket asociado es
  `#txtAsignarTicket`.
- Una grilla seleccionable de tareas propias del desarrollador logueado: `grillaselectasig`, con
  las clases `tabla-reducida tabla-select` habilitando el modo selección (evento jQuery
  `SeleccionFila` disparado sobre el control, con handler `(fila, valor, idx, sel) => ...` que recibe
  la fila completa). Se usa hoy en el flujo de pausar una tarea (no en el de asociar a un ticket, a
  diferencia de lo que asumía la descripción original de la tarea JKmate #6180 — confirmado con el
  desarrollador que esa es la clase/patrón real a reusar para la grilla).
  - **Corrección post-análisis (fase de apply)**: `grillaselectasig` en `misTareas` se puebla con
    `GET_ASIGNACION_DESC(IN_COD_DESARROLLADOR)`, pero ese webservice filtra `WHERE ES_DESCANSO = 1`
    (solo tareas marcadas como descanso) y devuelve únicamente 6 columnas (`COD_ASIGNACION_JK3`,
    `NRO_TICKET`, `COD_DESARROLLADOR`, `NOMBRE`, `DESCRIPCION`, `ESTADO_ASIGNACION`) — no alcanza para
    armar el payload completo de `UDP_ASIGNACION_JK3` (14 parámetros, incluyendo `HORAS_ESTIMADAS`,
    `PRIORIDAD`, `COD_PROCESO_SISTEMA`, `COD_TIPO_ASIGNACION_JK3`, `COD_EMPRESA`,
    `COD_DESARROLLADOR_RESP`, `FECHA_COMPROMISO`). Usarlo tal cual pondría esos campos en `NULL` al
    vincular una tarea existente (pérdida de datos real). Confirmado con el desarrollador: la grilla
    de "vincular tarea" en `detalleTicketInterno` puebla con **`GET_ASIGNACION_DESARROLLADORES`**
    (mismo SP que alimenta el kanban de `misTareas`, ya trae todos los campos), fijando
    `IN_COD_DESARROLLADOR = codDesarrollador`, `IN_TERMINADAS = 0` (solo tareas activas: POR INICIAR/
    INICIADA/REABIERTO) y el resto de sus 11 parámetros (`FECHA_INICIO_D`, `FECHA_INICIO_H`,
    `IN_PRIORIDAD`, `IN_COD_ASIGNACION_JK3`, `IN_ORDEN_DESC`, `IN_COD_DESARROLLADOR_RESP`,
    `IN_ESTADO_ASIGNACION`, `IN_COD_TIPO_ASIGNACION_JK3`, `IN_COD_EMPRESA`) en `undefined`/`null` (sin
    filtro adicional).

## Goals / Non-Goals

**Goals:**
- Reusar tal cual los mecanismos ya existentes (modal de creación de tarea, patrón de grilla
  seleccionable, procedimientos `SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3`) en vez de reimplementarlos
  en `detalleTicketInterno`.
- Minimizar controles nuevos: 2 botones, 1 grilla + 1 modal para "vincular tarea", 1 modal (copia
  reducida del de `misTareas`) para "vincular tarea nueva".

**Non-Goals:**
- No se toca ningún control/evento de `misTareas`.
- No se crea ningún modal de edición para el flujo de tarea existente (grilla + botón "Vincular"
  únicamente, sin paso intermedio).
- No se reimplementa la lógica de selección de grilla (`tabla-reducida tabla-select` +
  `FuncionesGrillas.seleccionado`/`obtenerFila`/`fila` ya alcanzan).

## Decisions

- **Grilla de selección de "vincular tarea"**: control `SELGRID` nuevo en `detalleTicketInterno`
  (no se comparte el control físico `grillaselectasig` de `misTareas`, que vive en otro formulario),
  con las mismas clases `tabla-reducida tabla-select` y poblada con `GET_ASIGNACION_DESARROLLADORES`
  (ver corrección arriba, no `GET_ASIGNACION_DESC`). Se define un ID propio (ej.
  `GRID_SELECT_ASIG_TICKET`) para no colisionar con `GRID_TAREAS` ya existente.
  - Alternativa descartada: crear una clase/componente reusable compartido entre formularios — el
    patrón JK3 no tiene una unidad de "componente" cross-formulario; cada formulario declara sus
    propios controles y reusa el patrón (clases CSS + API de `FuncionesGrillas`), no el control en
    sí. Consistente con cómo ya está resuelto en el propio `misTareas` (un control por uso, mismo
    patrón).
- **Botón "Vincular" de la modal de selección**: ejecuta `UDP_ASIGNACION_JK3` armando el payload con
  todos los campos de la fila seleccionada (`FuncionesGrillas.fila(id, index)` sobre el índice
  hallado con `FuncionesGrillas.buscarFila`) más `NRO_TICKET` sobrescrito con `codReclamo`. Se
  reusa el mismo shape de parámetros que ya arma `editarTarea()` en `misTareas`, para no divergir
  del contrato real de `UDP_ASIGNACION_JK3`.
- **Modal de "vincular tarea nueva"**: se clona el HTML/controles de `#modal-agregar-tarea` en
  `detalleTicketInterno` en vez de intentar reabrir el modal físico de `misTareas` desde otro
  formulario (los modales JK3 son controles de ESE formulario, no hay mecanismo de embeber un modal
  de un formulario distinto). El campo `#txtAsignarTicket` (o su equivalente clonado) se oculta con
  `.parent().hide()` (mismo patrón ya usado para mostrar/ocultar `#descripcionAEA` en
  `170421183-170422483-CONTROL_FORM_170422483_CLICK.js`) y se completa por código con `codReclamo`
  antes de invocar `SET_ASIGNACION_JK3`, replicando la lógica de `guardarNuevaTarea()`.
  - Alternativa descartada: mantener el campo visible pero deshabilitado - la tarea pide
    explícitamente ocultarlo, no solo deshabilitarlo.
- **Recarga de grilla**: ambos flujos, al finalizar, llaman a `recargarTareas()` (ya existente en
  `170421176-FORM_SCRIPTS.js`), sin necesidad de tocar esa función.

## Risks / Trade-offs

- [Duplicar HTML/lógica del modal de creación de tarea entre `misTareas` y `detalleTicketInterno`]
  → Mitigación: al no existir componentes compartidos entre formularios en JK3, es el costo esperado
  de la plataforma; se mitiga manteniendo el payload de `SET_ASIGNACION_JK3` idéntico al de
  `guardarNuevaTarea()` para que ambos flujos no diverjan en validaciones ni en contrato del SP.
- [`GET_ASIGNACION_DESARROLLADORES`/`UDP_ASIGNACION_JK3`/`SET_ASIGNACION_JK3` no estar linkeados como
  dependencia de `detalleTicketInterno` todavía] → Mitigación: verificar `dependencias/dependencias.json`
  de `detalleTicketInterno` al empezar el apply y linkear con confirmación explícita si faltan (ver
  tasks.md). Resuelto en la fase de apply (2026-09-29): los 3 quedaron linkeados tras confirmación
  explícita del desarrollador.
