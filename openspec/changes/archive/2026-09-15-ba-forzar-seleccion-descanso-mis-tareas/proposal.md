**Tarea JKmate:** #5988 -- JAKEMATE - Falta forzar selección de descanso al finalizar única tarea en curso

## Why

En la vista de tareas (`170421183-misTareas`), cuando un desarrollador tiene una sola tarea en
`EN_CURSO` y la arrastra hasta "Finaliza desarrollo", el modal de detención (`modal-detener`) llama a
`SET_DESCANSO_HORARIOS_DESA` sin pasarle `COD_ASIGNACION_JK3_PAUSA` (el evento
`CONTROL_FORM_17042411_CLICK.js` nunca lee `#txtcodasignacionjk3` en esa rama, y `onEnd` oculta a
propósito el selector `CONTROL_FORM_17042416` — "Motivo de pausa" — apenas se sale de `EN_CURSO`). El
procedure ya está preparado para dejar activa una tarea de descanso con ese parámetro cuando detecta
que el desarrollador quedó sin ninguna tarea de descanso abierta, pero al llegar `NULL` no tiene con
qué hacerlo: el desarrollador queda sin ninguna tarea activa, violando la regla de negocio de que
SIEMPRE debe haber una tarea activa (de descanso o de desarrollo).

## What Changes

- En el flujo de arrastrar una tarea fuera de `EN_CURSO` (`onEnd`, caso "sacar de EN_CURSO"), cuando
  la tarea arrastrada es la única activa en curso (`tareaActiva.length === 1`), el modal
  `modal-detener` deja de ocultar el selector "Motivo de pausa" (`CONTROL_FORM_17042416` /
  `grillaselectasig`) y lo vuelve obligatorio antes de poder confirmar "Detener".
- El handler del botón "Detener" (`CONTROL_FORM_17042411_CLICK.js`), en esa misma rama
  (`esDetencionPorMovimiento`), valida que haya una tarea de descanso seleccionada en
  `#txtcodasignacionjk3` cuando corresponde (única tarea activa) y, si falta, bloquea el envío con un
  aviso (`BSNotify`), igual que ya se hace hoy con la nota y el porcentaje.
- Ese valor seleccionado se pasa como `COD_ASIGNACION_JK3_PAUSA` al invocar
  `SET_DESCANSO_HORARIOS_DESA` (hoy ese parámetro no se envía nunca en esta rama), para que el
  procedure deje esa tarea de descanso como la nueva tarea activa del desarrollador.
- Cuando NO es la única tarea activa (hay otra tarea `EN_CURSO` o de descanso que sigue abierta), el
  comportamiento actual no cambia: el selector sigue oculto y no es obligatorio, porque la invariante
  de "siempre una tarea activa" ya se cumple sin intervención adicional.

## Capabilities

### New Capabilities
- `misTareas/forzar-descanso-al-finalizar-unica-tarea`: selector obligatorio de tarea de descanso al
  arrastrar la única tarea en curso fuera de `EN_CURSO`, y envío de esa selección al procedure que
  cierra el horario.

### Modified Capabilities
(ninguna -- no se modifica el contrato de ningún webservice/SP existente: `SET_DESCANSO_HORARIOS_DESA`
ya acepta `COD_ASIGNACION_JK3_PAUSA`, solo empieza a recibirlo en este caso puntual donde hoy llega
vacío)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (handler `onEnd` del Sortable, caso "sacar de EN_CURSO") y
  `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-17042411-CONTROL_FORM_17042411_CLICK.js`
  (validación y armado del payload de `SET_DESCANSO_HORARIOS_DESA`). Ambos son eventos JS ya
  existentes -- se editan directo los `.js`, sin tools MCP de estructura.
- **Tools MCP para el cambio estructural**: ninguna prevista -- el control `CONTROL_FORM_17042416`
  ("Motivo de pausa") y su grilla `grillaselectasig` ya existen en `modal-detener`; solo cambia cuándo
  se muestran/exigen desde JS. Si al implementar se detecta que hace falta ajustar alguna propiedad
  del control (ej. `REQUERIDO`), se usará `modificar_control` + `compilar_y_previsualizar` en esa
  instancia.
- **Cambios de BD**: sin cambios de esquema -- `SET_DESCANSO_HORARIOS_DESA` ya soporta
  `COD_ASIGNACION_JK3_PAUSA` como parámetro opcional; el cambio es exclusivamente del lado del
  formulario (qué le envía).
- **Dependencias nuevas**: ninguna -- se reutiliza el webservice ya declarado en
  `dependencias/dependencias.json` de este formulario.
