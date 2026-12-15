## Context

El modal `#modal-detalle-tarea` (`abm/misTareas`, carpeta `170421183-misTareas`) ya tiene, en
`form.html`, la estructura de controles relevante para este change:

- Panel "Comentario interno" (`CONTROL_FORM_17042380`): `#textarea-comentario`,
  `#BUTTON_ADJ_ARCHIVOS`, `#BUTTON_ENVIAR` — es el compositor de mensajes.
- Panel "Control de horarios" (`CONTROL_FORM_17042384`): contiene `#contenedor-historial`
  (Planificación, alimentado por `GET_HORARIOS_ASIGNACION`) y `#contenedor-mensajes` (hilo de chat,
  alimentado por `PROC_GET_MENSAJES_ASIGNACION`/`PROC_INSERT_MENSAJES_ASIGNACION`).
- Flujo de adjuntos inline: panel `CONTROL_FORM_17042425` (`#INPUT_ADJ`, `#BTN_AGREGAR_AD`) +
  listado en panel `CONTROL_FORM_17042421` / grilla `CONTROL_FORM_17042422`.
- Panel "Acciones" (`CONTROL_FORM_17042385`): botón derivar `#CONTROL_FORM_17042393`.
- Botones "ver más" (`.btn-vermas`, `verMas()`/`actualizarBotonesVerMas()` en
  `170421183-FORM_SCRIPTS.js`) sobre `#descripcion-ticket` y `#contenedor-adjuntos-ticket`.
- Panel "Otras tareas del ticket" (`CONTROL_FORM_17042386`, `#lista-pendientes`, alimentado por
  `PROC_GET_TAREAS_ASOCIADAS`).
- Panel "Agenda / planificación" (`panel-agenda-tarea`, `#agenda-lista`, alimentado por
  `PROC_GET_AGENDAS_TICKET_ADMIN`).
- `.modal-content` / `.modal-title` del modal raíz (`modal-detalle-tarea`, COD
  `17042377`) y badge `#prioridad-ticket` (panel "Datos de la tarea", `CONTROL_FORM_17042383`).

De los cuatro procedures que alimentan usuarios en el modal, solo `GET_HORARIOS_ASIGNACION`
devuelve `ALIAS_USUARIO` sin fallback a nombre (ver proposal.md - Impact); los otros tres
(`PROC_GET_MENSAJES_ASIGNACION`, `PROC_GET_TAREAS_ASOCIADAS`, `PROC_GET_AGENDAS_TICKET_ADMIN`) ya
usan `COALESCE(NOMBRE, ALIAS)`.

## Goals / Non-Goals

**Goals:**
- Consolidar comentario + chat en una única sección del modal, sin tocar el modelo de datos de
  `MENSAJES_ASIGNACION`.
- Extraer el flujo de adjuntos a un modal propio, reutilizando el patrón ya implementado en
  `detalleTicket` (mismo módulo de tickets) en vez de diseñar uno nuevo.
- Corregir la única inconsistencia real de nombre/alias detectada (`GET_HORARIOS_ASIGNACION`) sin
  tocar los tres procedures que ya están correctos.
- Cambios de estilo (borde por prioridad, "ver más", loaders, espaciado) aislados en CSS/JS del
  formulario, sin alterar ningún contrato de datos.

**Non-Goals:**
- No se rediseña el modelo de datos de mensajes/comentarios (sigue siendo una sola tabla
  `MENSAJES_ASIGNACION` con `COD_CATEGORIA_MENSAJE`); solo cambia su presentación.
- No se modifica la lógica de negocio de agenda, planificación, derivación ni archivado de tareas.
- No se migra el formulario `detalleTicket` ni se centraliza su modal de adjuntos en un componente
  compartido — este change solo replica su patrón dentro de `misTareas`.

## Decisions

- **Reutilizar el patrón de modal de adjuntos de `detalleTicket` en vez de diseñar uno nuevo**:
  mantiene consistencia visual entre ambos formularios del módulo de tickets y evita duplicar
  decisiones de UX ya validadas. Alternativa descartada: diseñar un modal propio para `misTareas` —
  más trabajo y riesgo de otra inconsistencia visual entre formularios hermanos.
- **Unificar comentario+chat fusionando el compositor existente dentro del contenedor de
  `#contenedor-mensajes`, sin crear un control nuevo**: el compositor (`#textarea-comentario`,
  `#BUTTON_ADJ_ARCHIVOS`, `#BUTTON_ENVIAR`) y el listado ya usan la misma tabla
  (`MENSAJES_ASIGNACION`); solo se reubica el layout (eliminar el card `CONTROL_FORM_17042380` como
  panel independiente, mover sus controles al bloque de `CONTROL_FORM_17042384`). Alternativa
  descartada: crear un control HTML nuevo desde cero — innecesario, ya existen los controles.
- **Corregir solo `GET_HORARIOS_ASIGNACION`, no tocar los otros tres procedures**: ya tienen el
  fallback correcto (confirmado leyendo su DDL en `dependencias/webservices/`); tocarlos sin
  necesidad violaría el alcance de la tarea #6518 ("fix de nombre/alias en los procedures
  involucrados", no una reescritura general).
- **Script de `GET_HORARIOS_ASIGNACION` vía `db-scripts/misTareas/pendientes/`, no ejecución
  directa**: regla dura del repo (`CLAUDE.md` - Seguridad de datos); el agente no ejecuta DDL sin
  confirmación explícita del desarrollador, aunque pueda correrlo luego con `query_database`.

## Risks / Trade-offs

- [Mover el compositor de mensajes fuera de su card original puede romper CSS que asuma la
  jerarquía actual (`CONTROL_FORM_17042380 > .card-body`)] → revisar y ajustar los selectores CSS
  del formulario que dependan de esa jerarquía al reubicar los controles; verificar visualmente con
  `compilar_y_previsualizar` + captura antes de dar la tarea por terminada.
- [`GET_HORARIOS_ASIGNACION` es consumido también por `abm/control_horarios_desarrolladores` y
  `abm/panel_desarrolladores` (ver `JKMT_DONDE_SE_USA` en proposal.md - Impact)] → el cambio es
  envolver `ALIAS_USUARIO` en `COALESCE(NOMBRE, ALIAS)` sin tocar nombre/tipo del campo de salida,
  por lo que ambos consumidores siguen recibiendo el mismo campo, con mejor dato. Riesgo evaluado
  como BAJO; igual conviene una revisión visual rápida de esos dos formularios después de aplicar
  el script.
- [Extraer el modal de adjuntos puede dejar huérfanos los controles inline actuales
  (`CONTROL_FORM_17042425`, `CONTROL_FORM_17042421`, grilla `CONTROL_FORM_17042422`) si no se
  eliminan explícitamente] → `tasks.md` incluye eliminarlos con `eliminar_control` como parte del
  mismo lote de cambios estructurales, no dejarlos sueltos sin usar.

## Migration Plan

No aplica migración de datos. El único cambio de esquema es la modificación (no creación) del
procedure `GET_HORARIOS_ASIGNACION`, gestionada vía
`db-scripts/misTareas/pendientes/` siguiendo el protocolo de confirmación humana del repo. No hay
estrategia de rollback especial más allá de revertir ese script puntual si se detecta un problema
en los tres consumidores identificados.
