**Tarea JKmate:** #6163 -- Bug: tarjeta de tarea "descanso" compartida no se muestra para todos los desarrolladores en Mis tareas

## Why

En el tablero de `170421183-misTareas`, una tarea "descanso" es una `ASIGNACION_JK3` compartida:
varios desarrolladores pueden tener simultáneamente su propia fila activa
(`HORARIOS_DESARROLLADORES`, `HORARIO_FIN` nulo) apuntando al mismo `COD_ASIGNACION_JK3`. La
columna `EN_CURSO` hoy solo muestra 1 tarjeta para ese descanso compartido en vez de una por
desarrollador, dejando invisibles a los demás desarrolladores en descanso -- se confirmó contra la
base real que `COD_ASIGNACION_JK3=5842` (`ES_DESCANSO=1`) tenía 4 desarrolladores simultáneos.

## What Changes

- En `recargarTareas()` (`eventos/170421183-FORM_SCRIPTS.js`), la fusión de "tareas activas" (`GET_ACTUAL_HORARIOS_DES`)
  con la lista general (`GET_ASIGNACION_DESARROLLADORES`) deja de usar `COD_ASIGNACION_JK3` como
  clave única de tarjeta: pasa a una clave compuesta `COD_ASIGNACION_JK3 + COD_DESARROLLADOR`, de
  forma que N desarrolladores compartiendo el mismo descanso activo produzcan N tarjetas
  independientes en `EN_CURSO` en vez de colapsar a 1.
- `window.tareasMap` pasa a indexarse por esa misma clave compuesta (hoy indexado solo por
  `String(COD_ASIGNACION_JK3)`), preservando una entrada por tarjeta renderizada -- incluidas las
  N tarjetas de un mismo descanso compartido.
- El atributo `data-id` de la tarjeta (`construirTarea()`) y, en consecuencia, todo punto del
  archivo que hoy lee/escribe usando ese id como clave de `window.tareasMap` (drag & drop
  `onEnd`/`onUpdate` del Sortable, `calcularPosicionLogicaDestino`, `persistirOrdenKanban`,
  `moverTareaEnPaginacion`/`quitarTareaDePaginacion`/`agregarTareaAPaginacion`,
  `cambiarEstadoTarea`, `verDetalleTarea` y los handlers de "Iniciar"/"Detener" tarea) se revisan
  para operar sobre la clave compuesta cuando la tarjeta corresponde a un descanso compartido, de
  forma que cada tarjeta mantenga su propia identidad para click/detalle/drag&drop.
- No se modifica el modelo de datos (`ASIGNACION_JK3`/`HORARIOS_DESARROLLADORES`) ni los
  procedures `GET_ASIGNACION_DESARROLLADORES`/`GET_ACTUAL_HORARIOS_DES` -- ya devuelven una fila
  por desarrollador correctamente; el problema es puramente de fusión/renderizado en el JS del
  formulario.

## Capabilities

### New Capabilities
- `misTareas/tarjetas-descanso-compartido`: cuando una tarea de descanso está activa
  simultáneamente para varios desarrolladores, la columna `EN_CURSO` del tablero de
  `170421183-misTareas` renderiza una tarjeta por cada desarrollador activo (no colapsa a 1), y
  cada tarjeta mantiene identidad propia para click/detalle/drag&drop sin cruzarse con las de
  otros desarrolladores que comparten el mismo descanso.

### Modified Capabilities
- `misTareas/carga-progresiva-tablero-kanban`: el requirement que fija `window.tareasMap`
  indexado únicamente por `String(COD_ASIGNACION_JK3)` ("una entrada por cada tarea... no SHALL
  producirse tarjetas duplicadas") pasa a permitir múltiples entradas para un mismo
  `COD_ASIGNACION_JK3` cuando representan tarjetas de descanso compartido de distintos
  desarrolladores, indexadas por la clave compuesta `COD_ASIGNACION_JK3 + COD_DESARROLLADOR`. El
  resto del comportamiento de paginación/renderizado inmediato de tareas activas no cambia.

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (evento ya existente: función `recargarTareas()` y todos los puntos listados en "What Changes"
  que hoy asumen `COD_ASIGNACION_JK3` como clave única de tarjeta). Se edita directamente el `.js`
  del evento (no requiere `crear_evento_*`, ya existe) y se recompila con
  `compilar_y_previsualizar` al terminar.
- **Tools MCP:** ninguna de estructura (no se crean/modifican controles, columnas de grilla,
  webservices, browsers ni reportes) -- solo edición directa del evento existente + compilación.
- **Cambios de BD:** sin cambios de esquema. No se toca `ASIGNACION_JK3`, `HORARIOS_DESARROLLADORES`
  ni ningún procedure.
- **Dependencias:** sin dependencias nuevas a declarar en `dependencias/dependencias.json`.
