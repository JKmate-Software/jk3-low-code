**Tarea JKmate:** #6092 -- Persistir orden de cartas en tablero Kanban de Mis Tareas

## Why

El tablero Kanban de `/abm/misTareas` hoy no tiene ningún orden manual persistido: `GET_ASIGNACION_DESARROLLADORES`
ordena cada columna por `ES_ACTUAL`, un `ORDEN` calculado por `CASE ESTADO_ASIGNACION` (fijo por estado, no
elegible por el usuario), `PRIORIDAD` y fecha de creación. El desarrollador no puede decidir en qué posición
queda una tarjeta dentro de su columna, ni conservar esa posición entre recargas -- cada vez que se recarga el
tablero, las tarjetas vuelven a ese orden fijo. Se busca una experiencia equivalente a Trello/Jira/GitHub
Projects: el usuario arrastra una tarjeta a la posición que quiere (dentro de la misma columna o a otra) y esa
posición se guarda de inmediato, sin botón de guardar.

## What Changes

- Se agrega `ASIGNACION_JK3.ORDEN_KANBAN` (INTEGER, nullable), un orden manual persistido con alcance por
  `ESTADO_ASIGNACION` (columna), no global.
- `GET_ASIGNACION_DESARROLLADORES` suma `ORDEN_KANBAN` ascendente (`NULLS LAST`) al `ORDER BY`, después de
  `ES_ACTUAL`/`ORDEN` y antes de `FECHA_COMPROMISO` (ascendente, `NULLS LAST`) y `PRIORIDAD` (descendente,
  `NULLS LAST` -- **invertida** respecto a como ordenaba antes), que a su vez preceden a la fecha de creación.
  **Corrección post-prueba manual (Decisión 6 de design.md):** el diseño original ponía `PRIORIDAD` antes que
  `ORDEN_KANBAN`, por lo que el orden manual no tenía efecto entre tarjetas de distinta prioridad -- corregido
  tras probarlo con el desarrollador. Como consecuencia, el alta de tarea nueva (`SET_ASIGNACION_JK3`, más
  abajo) deja de insertarse siempre en la primera posición absoluta.
- Se crea un procedure nuevo y liviano (`SET_ORDEN_KANBAN_ASIGNACION`) que persiste la posición de una tarjeta
  al soltarla (misma columna o cambio de columna), reindexando de forma contigua solo el rango de filas
  afectado de la(s) columna(s) involucrada(s) -- nunca toda la columna, nunca con huecos tipo 1000/2000/3000.
- `SET_TAREA_HORARIOS_DESA` (invocado desde el modal "Iniciar tarea" de `170421183-misTareas`
  (`CONTROL_FORM_17042406_CLICK`), el procedure que realmente fija `ESTADO_ASIGNACION = 'INICIADA'` para la
  tarea que arranca) se extiende para asignar automáticamente a esa fila el `ORDEN_KANBAN` más bajo de la
  columna `INICIADA` (primera posición), cubriendo los dos casos que hacen que una tarea *entre* a ser la
  `EN_CURSO` (columna visual distinta de `INICIADA`, mismo estado real): reanudar una tarea pausada y
  reemplazar la tarea en curso por otra.
  **Fuera de alcance (decidido con el desarrollador):** pausar la tarea en curso pasa por otros dos
  procedures -- `SET_DESCANSO_HORARIOS_DESA` (drag desde `EN_CURSO`, vía el modal "Detener") y
  `SET_DESCANSO_DESARROLLADOR` (botón de timer sin drag) -- que **no** se tocan en este change; esa tarea
  queda sin `ORDEN_KANBAN` asignado (al final de su columna) hasta que se la reordene manualmente o pase por
  otro procedure. Ver `spec.md` -- "Fuera de alcance".
  **Corrección post-revert:** una versión anterior de este change asumía que `SET_INI_ASIGNACION` era ese
  punto único y se revirtió el 2026-09-22 al comprobarse que no lo era (`SET_INI_ASIGNACION` no lo invoca
  ningún evento de este formulario -- ver `db-scripts/misTareas/aplicados/20260922-revertir-orden-kanban-asignacion.sql`).
  `SET_INI_ASIGNACION` queda fuera de alcance de este change.
- `SET_ASIGNACION_JK3` (alta de tarea nueva, siempre en `POR INICIAR`) se extiende para asignar `ORDEN_KANBAN`
  comparando `FECHA_COMPROMISO`/`PRIORIDAD` de la fila insertada contra las tarjetas ya existentes de esa
  columna (no siempre primera posición -- ver Decisión 6 de design.md) -- cubre tanto el alta desde la web
  como desde `crear_tarea` (MCP de tickets), que usa el mismo procedure.
- El frontend (`170421183-FORM_SCRIPTS.js`) detecta origen/destino en los handlers de `Sortable` ya en uso
  (`group: 'kanban-shared'`), calcula la posición de destino contra el orden lógico completo de la columna
  (`window.tareasMap`, no solo lo renderizado por la paginación de `carga-progresiva-tablero-kanban`), envía la
  nueva posición vía `WebserviceJKMT.Ejecutar()` y reordena la columna en el cliente sin recargar todo el
  tablero.
- La sección "Archivados" no se toca: sigue sin orden personalizado, como hoy.

## Capabilities

### New Capabilities
- `misTareas/orden-persistente-tablero-kanban`: persistencia del orden manual de tarjetas dentro de cada
  columna del tablero Kanban (drag & drop del usuario) y asignación automática de primera posición en
  transiciones de estado específicas (alta de tarea, pasaje a `INICIADA`).

### Modified Capabilities

(ninguna -- `carga-progresiva-tablero-kanban` sigue cumpliéndose sin cambios en sus requisitos observables: el
lote inicial, el scroll infinito por columna, `window.tareasMap` y el drag & drop entre columnas vía `Sortable`
siguen funcionando igual; lo único que cambia es que ahora, al soltar una tarjeta, además de la actualización de
estado ya existente se persiste su posición -- eso es un requisito nuevo de la capability de este change, no una
modificación de la de lazy loading. `actualizacion-automatica-listado` y `bloqueo-mover-descanso-activo` tampoco
cambian: el refresco automático sigue repintando con los datos vigentes -- ahora incluyen `ORDEN_KANBAN` -- y el
bloqueo de sacar un descanso activo de `EN_CURSO` sigue actuando antes de cualquier persistencia de estado o
posición.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js` --
  handlers de la instancia `Sortable` por `.kanban-list` (`onEnd`/`onAdd`/`onRemove`, línea ~702) para detectar
  y enviar la nueva posición, y la función que reordena visualmente la columna en el cliente tras soltar.
- **Tools MCP para el cambio estructural**: ninguna sobre controles/columnas de grilla -- solo lógica JS de
  eventos ya existentes. `crear_evento_control` solo si hace falta un handler nuevo que hoy no existe (a
  confirmar en design.md).
- **Cambios de BD**: sí -- columna nueva `ASIGNACION_JK3.ORDEN_KANBAN` y alteración de `SET_TAREA_HORARIOS_DESA`,
  `SET_ASIGNACION_JK3`, `GET_ASIGNACION_DESARROLLADORES`, más un procedure nuevo `SET_ORDEN_KANBAN_ASIGNACION`.
  Todo el DDL se redacta en `db-scripts/misTareas/pendientes/` (no se ejecuta directo) y queda condicionado a
  confirmación explícita del desarrollador antes de aplicarse. **Nota de riesgo**: la descripción original de la
  tarea #6092 advierte que otra tarea en curso podría estar tocando estos mismos objetos
  (`GET_ASIGNACION_DESARROLLADORES`, `SET_INI_ASIGNACION`, `CAMBIAR_ESTADO_ASIGNACION`); el DDL relevado en esta
  exploración (vía `extract_ddl` contra la base real) coincide con el análisis de la tarea y no se encontró
  ningún script pendiente en conflicto en este repo, pero esa advertencia no se pudo descartar del todo (podría
  ser trabajo de otro desarrollador no reflejado acá) -- confirmar con el desarrollador antes de aplicar el
  script.
- **Dependencias nuevas a declarar en `dependencias.json`**: si `SET_ORDEN_KANBAN_ASIGNACION` se expone como
  webservice nuevo, se linkea con confirmación explícita antes de usarlo desde el evento. Los webservices
  existentes que se modifican (`SET_INI_ASIGNACION`, `SET_ASIGNACION_JK3`, `GET_ASIGNACION_DESARROLLADORES`) ya
  están linkeados, no requieren declaración nueva.
- **Consumidores fuera de `170421183-misTareas` de los procedures modificados** (relevado con
  `JKMT_DONDE_SE_USA`, búsqueda de texto sobre el código de eventos -- evidencia fuerte, no verdad absoluta):
  - `GET_ASIGNACION_DESARROLLADORES`: además de `abm/misTareas` (`FORM_ONLOAD`/`FORM_SCRIPTS`), lo usa
    `abm/control_horarios_desarrolladores` (`FORM_SCRIPTS`). Agregar `ORDEN_KANBAN` al resultado es riesgo
    **BAJO** (columna nueva, no rompe consumidores existentes); sumar `ORDEN_KANBAN` al `ORDER BY` es riesgo
    **MEDIO** para ese formulario (misma firma, cambia el orden de filas que recibe) -- verificar en `tasks.md`
    que `control_horarios_desarrolladores` no dependa del orden actual de esta consulta.
  - `SET_ASIGNACION_JK3`: además de `abm/misTareas`, lo usa `abm/panel_desarrolladores` (`FORM_SCRIPTS`).
    Asignar `ORDEN_KANBAN` internamente al insertar es riesgo **MEDIO** (misma firma, cambia lógica interna) --
    no afecta los parámetros ni el resultado que ese formulario ya consume, pero conviene confirmar que
    `panel_desarrolladores` no asuma nada sobre el estado de `ORDEN_KANBAN` (hoy no existe, por lo que no
    debería).
  - `SET_TAREA_HORARIOS_DESA`: además de `abm/misTareas` (modal "Iniciar tarea", `CONTROL_FORM_17042406_CLICK`),
    lo usa `abm/control_horarios_desarrolladores` (`FORM_SCRIPTS`, vía `WebserviceJKMT.EjecutarVCS`). Asignar
    `ORDEN_KANBAN` internamente a la tarea que pasa a `INICIADA` es riesgo **BAJO/MEDIO** (misma firma
    `RESULTADO INTEGER`/`MENSAJE VARCHAR(300)`, cambia lógica interna, no el contrato ni el resultado que ese
    formulario consume) -- no se identifica dependencia de `control_horarios_desarrolladores` sobre
    `ORDEN_KANBAN` (hoy no existe, por lo que no debería asumir nada sobre él).
  - `SET_INI_ASIGNACION`: se descarta del alcance de este change -- se verificó (grep sobre `eventos/*.js` de
    `170421183-misTareas`) que ningún evento de este formulario lo invoca. La suposición de que era "el único
    punto que fija `ESTADO_ASIGNACION = 'INICIADA'`" es la misma que causó el revert de BD del 2026-09-22; no
    se repite acá y no se extiende este procedure.
