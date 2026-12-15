**Tarea JKmate:** #6605 -- Delay de 0.5s antes de mostrar loader (dots) en detalle de tarea - abm/misTareas

## Why

En `abm/misTareas`, el loader `.loader-carga-primary` del modal `#modal-detalle-tarea` (definido en
`misTareas/loaders-dots-modal-detalle`) se muestra desde el instante en que arranca cada carga vía
webservice, sin ningún umbral mínimo. Cuando la respuesta llega casi de inmediato, el loader llega a
pintarse y desaparecer en el mismo frame, generando un parpadeo visual molesto que no aporta
información útil al usuario.

## What Changes

- El loader `.loader-carga-primary` de cada componente del modal de detalle de tarea solo debe
  aparecer si la carga del webservice correspondiente supera los 500ms de duración.
- Si la carga resuelve antes de los 500ms, el loader no debe llegar a pintarse en ningún momento (ni
  un frame).
- Una vez mostrado (porque se superó el umbral), se oculta normalmente al terminar la carga — sin
  cambios de comportamiento adicionales en el ocultamiento.
- Fuera de alcance: no se cambia el diseño/estilo del loader, ni se extiende este comportamiento a
  loaders fuera del modal de detalle de tarea de `abm/misTareas`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/loaders-dots-modal-detalle`: se agrega el requisito de que el loader solo se muestre si
  la carga del webservice supera los 500ms, en vez de mostrarse de forma inmediata.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/` (`abm/misTareas`) — eventos
  JS de los componentes del modal `#modal-detalle-tarea` que hoy togglean `.loader-carga-primary` al
  iniciar cada llamada a `WebserviceJKMT.Ejecutar()` (descripción/adjuntos vía
  `GET_ARCHIVO_ASIGNACION`, chat vía `PROC_GET_MENSAJES_ASIGNACION`, planificación vía
  `GET_HORARIOS_ASIGNACION`, agenda vía `PROC_GET_AGENDAS_TICKET_ADMIN`, "otras tareas" vía
  `PROC_GET_TAREAS_ASOCIADAS`).
- **Tools MCP para el cambio**: ninguna de estructura — es lógica de timing dentro de eventos JS ya
  existentes, se edita directo el `.js` en `eventos/` (ver `AGENTS.md` del formulario, punto 3).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
