## Purpose

Persiste el orden manual de las tarjetas dentro de cada columna del tablero Kanban de `170421183-misTareas`
(`ASIGNACION_JK3.ORDEN_KANBAN`, con alcance por `ESTADO_ASIGNACION`), tanto por acción del usuario (drag & drop)
como por transiciones de estado automáticas que deben insertar una tarjeta primera en su columna.

## Fuera de alcance (limitación conocida de este change)

Pausar la tarea en curso -- por drag (arrastrar la tarjeta de `EN_CURSO` a otra columna, persistido vía el
modal "Detener" y `SET_DESCANSO_HORARIOS_DESA`) o por el botón de timer sin drag (`SET_DESCANSO_DESARROLLADOR`)
-- **no** asigna `ORDEN_KANBAN` en este change. Ninguno de esos dos procedures se toca acá: la tarea pausada
queda con `ORDEN_KANBAN` en su valor previo (o `NULL` si la columna destino todavía no fue materializada),
apareciendo al final de su columna (`NULLS LAST`) hasta que se la reordene manualmente o pase por alguno de los
procedures que sí asignan orden (`SET_TAREA_HORARIOS_DESA`, `SET_ASIGNACION_JK3`, `SET_ORDEN_KANBAN_ASIGNACION`).
Motivo: se detectó durante la implementación que estos dos procedures (no `SET_INI_ASIGNACION` ni
`SET_TAREA_HORARIOS_DESA`) son el punto real de esa transición, y además `SET_DESCANSO_HORARIOS_DESA` puede
mover la tarjeta a una columna elegida por drag cuya posición (`evt.newIndex`) no llega hoy hasta el modal
"Detener" donde se persiste -- extenderlo bien requiere plomería de frontend adicional no trivial. Se decidió
con el desarrollador dejarlo para un change de seguimiento en vez de ampliar el alcance de este.

## ADDED Requirements

### Requirement: Persistencia del orden dentro de una columna
`ASIGNACION_JK3.ORDEN_KANBAN` SHALL almacenar la posición manual de una tarjeta, con alcance por
`ESTADO_ASIGNACION` (columna) -- el mismo valor de `ORDEN_KANBAN` no implica el mismo orden relativo entre
tarjetas de columnas distintas.

#### Scenario: El orden persiste entre recargas
- **WHEN** el usuario reordena tarjetas dentro de una columna y luego recarga `/abm/misTareas` (o se dispara
  `recargarTareas()` por el refresco automático o el botón "Refrescar")
- **THEN** `GET_ASIGNACION_DESARROLLADORES` devuelve las tarjetas de esa columna en el mismo orden que el usuario
  dejó, sin depender de la sesión ni del navegador

### Requirement: Orden de lectura en `GET_ASIGNACION_DESARROLLADORES`
`GET_ASIGNACION_DESARROLLADORES` SHALL ordenar por `ORDEN_KANBAN` ascendente (`NULLS LAST`) dentro de cada
`ESTADO_ASIGNACION`, aplicado después de `ES_ACTUAL` y `ORDEN` (el `CASE` existente sobre `ESTADO_ASIGNACION`),
y antes de `FECHA_COMPROMISO` (ascendente, `NULLS LAST`) y `PRIORIDAD` (descendente, `NULLS LAST` -- mayor
prioridad primero), que a su vez preceden al desempate actual por fecha de creación. **Corrección post-prueba
manual:** el diseño original de este change ponía `PRIORIDAD` (ascendente) antes que `ORDEN_KANBAN`, lo que
hacía que el orden manual no tuviera ningún efecto visible entre tarjetas de distinta prioridad -- corregido
tras confirmarlo con el desarrollador: el orden manual domina siempre.

#### Scenario: El orden manual domina incluso entre tarjetas de distinta prioridad
- **WHEN** dos tareas del mismo `ESTADO_ASIGNACION` tienen `PRIORIDAD` distinta, y el usuario arrastra la de
  menor prioridad a una posición anterior a la de mayor prioridad
- **THEN** `GET_ASIGNACION_DESARROLLADORES` respeta el `ORDEN_KANBAN` manual y devuelve primero la que el
  usuario dejó primera, sin importar que su `PRIORIDAD` sea menor

#### Scenario: Dos tarjetas con el mismo ORDEN_KANBAN (ninguna tocada aún) desempatan por fecha de compromiso y prioridad
- **WHEN** dos tareas del mismo `ESTADO_ASIGNACION` todavía no tienen `ORDEN_KANBAN` asignado
- **THEN** `GET_ASIGNACION_DESARROLLADORES` devuelve primero la de `FECHA_COMPROMISO` más próxima (las que no
  tienen fecha cargada quedan al final), y a igual fecha, la de `PRIORIDAD` más alta (Crítica/Urgente antes
  que Baja)

### Requirement: Reordenar dentro de la misma columna
Al soltar una tarjeta en una nueva posición dentro de la misma columna (evento `onEnd`/`onUpdate` de la
instancia `Sortable` de `.kanban-list` en `170421183-FORM_SCRIPTS.js`), el sistema SHALL invocar de inmediato
(vía `WebserviceJKMT.Ejecutar()`) el procedure que persiste la nueva posición, sin requerir una acción de
guardado explícita del usuario.

#### Scenario: Arrastrar una tarjeta a una posición intermedia de su columna
- **WHEN** el usuario arrastra una tarjeta de la posición 4 a la posición 1 dentro de la misma columna
- **THEN** la tarjeta arrastrada queda con el `ORDEN_KANBAN` más bajo de esa columna y las demás tarjetas de esa
  columna quedan reindexadas de forma contigua (sin huecos ni valores repetidos) reflejando el nuevo orden

### Requirement: Mover una tarjeta a otra columna en una posición elegida
Al soltar una tarjeta en otra columna **sin que `EN_CURSO` sea el origen ni el destino** (movimiento directo
vía `cambiarEstadoTarea()`/`CAMBIAR_ESTADO_ASIGNACION`, sin pasar por los modales "Iniciar tarea" o
"Detener"), el sistema SHALL persistir en la misma operación tanto el nuevo estado como la posición elegida
dentro de la columna destino, sin recargar el tablero completo para reflejar el cambio. Los movimientos
que involucran `EN_CURSO` como origen o destino se resuelven por otros procedures (ver "Fuera de alcance" y
el Requirement "Primera posición al pasar a INICIADA").

#### Scenario: Mover una tarjeta de "POR INICIAR" a "REABIERTO" en el medio de la columna destino
- **WHEN** el usuario arrastra una tarjeta desde `POR INICIAR` y la suelta entre la 2ª y 3ª tarjeta de la
  columna `REABIERTO`
- **THEN** la tarjeta queda con `ESTADO_ASIGNACION = 'REABIERTO'`, con un `ORDEN_KANBAN` ubicado entre el de esas
  dos tarjetas, y la columna `REABIERTO` queda reindexada de forma contigua sin duplicar `ORDEN_KANBAN`

### Requirement: Cálculo del índice de destino contra el orden lógico completo
El índice de destino que se envía al persistir una posición SHALL calcularse contra el orden lógico completo de
la columna (`window.tareasMap`, poblado desde `GET_ASIGNACION_DESARROLLADORES`), no solo contra las tarjetas
actualmente renderizadas en el DOM por la paginación de `carga-progresiva-tablero-kanban`.

#### Scenario: Reordenar dentro de una columna con lotes pendientes de cargar
- **WHEN** una columna tiene más tareas que el tamaño de lote configurado y el usuario arrastra una tarjeta ya
  renderizada a una posición cercana al final de las tarjetas visibles
- **THEN** la posición persistida corresponde a su lugar en el orden lógico completo de la columna (incluyendo
  las tarjetas de esa columna todavía no renderizadas), no a un índice calculado solo sobre el DOM

### Requirement: Posición al dar de alta una tarea nueva, según fecha de compromiso y prioridad
Toda tarea nueva insertada por `SET_ASIGNACION_JK3` (siempre con `ESTADO_ASIGNACION = 'POR INICIAR'`) SHALL
recibir un `ORDEN_KANBAN` calculado comparando su `FECHA_COMPROMISO` y `PRIORIDAD` contra las tarjetas ya
existentes en la columna `POR INICIAR` de ese desarrollador (recorridas en su `ORDEN_KANBAN` actual, que ya
refleja cualquier orden manual previo -- las tarjetas existentes nunca se reordenan entre sí, solo se calcula
dónde entra la nueva), sin importar si el alta se originó desde `/abm/misTareas` o desde `crear_tarea` (MCP de
tickets, que usa el mismo procedure). **Corrección post-prueba manual:** el diseño original de este change
insertaba toda tarea nueva siempre en la primera posición absoluta -- corregido tras confirmarlo con el
desarrollador.

#### Scenario: Tarea nueva con fecha de compromiso más próxima que las existentes
- **WHEN** se crea una tarea nueva con `FECHA_COMPROMISO` más próxima que la de todas las tarjetas ya
  existentes en `POR INICIAR` de ese desarrollador
- **THEN** la tarea nueva aparece primera en la columna `POR INICIAR` la próxima vez que se consulta
  `GET_ASIGNACION_DESARROLLADORES`

#### Scenario: Tarea nueva sin fecha de compromiso, con prioridad más alta que las existentes
- **WHEN** se crea una tarea nueva vía `crear_tarea` (MCP de tickets) sin `FECHA_COMPROMISO`, para un
  desarrollador cuyas tarjetas existentes en `POR INICIAR` tampoco tienen `FECHA_COMPROMISO` cargada, pero con
  `PRIORIDAD` más alta que todas ellas
- **THEN** la tarea nueva aparece antes que esas tarjetas (empatadas en fecha, desempatadas por prioridad)

#### Scenario: Tarea nueva con fecha de compromiso más lejana que una existente
- **WHEN** se crea una tarea nueva cuya `FECHA_COMPROMISO` es posterior a la de al menos una tarjeta ya
  existente en `POR INICIAR`
- **THEN** la tarea nueva queda ubicada después de esa tarjeta, no en la primera posición

### Requirement: Primera posición al pasar a INICIADA (entrando a EN_CURSO)
`SET_TAREA_HORARIOS_DESA` (invocado desde el modal "Iniciar tarea" de `170421183-misTareas`, al reanudar una
tarea pausada o reemplazar la tarea en curso por otra -- ambos casos hacen que la tarea seleccionada pase a
ser la nueva `EN_CURSO`, con `ESTADO_ASIGNACION = 'INICIADA'` en la base) SHALL asignar a esa tarea el
`ORDEN_KANBAN` más bajo de la columna `INICIADA` en la misma operación. **No cubre pausar la tarea en
curso** (ver "Fuera de alcance" -- esa transición usa otros procedures que este change no toca).

#### Scenario: Reemplazar la tarea en curso por otra
- **WHEN** el desarrollador reemplaza la tarea en curso por otra tarea que pasa a `INICIADA`
- **THEN** la tarea que pasa a `INICIADA` queda con el `ORDEN_KANBAN` más bajo de esa columna, apareciendo
  primera

### Requirement: Consistencia de ORDEN_KANBAN dentro de una columna
Después de cualquier alta, cambio de estado o reordenamiento manual, el sistema SHALL garantizar que no existan
dos tarjetas con el mismo `ORDEN_KANBAN` dentro de la misma columna (`ESTADO_ASIGNACION`).

#### Scenario: Varios movimientos sucesivos no generan duplicados
- **WHEN** se ejecutan varios movimientos consecutivos (reordenar dentro de una columna, mover entre columnas,
  crear una tarea nueva, reanudar o reemplazar la tarea en curso) sobre el mismo desarrollador
- **THEN** en ningún momento existen dos tarjetas de una misma columna con el mismo `ORDEN_KANBAN`

### Requirement: Archivados sin orden personalizado
La sección "Archivados" del tablero SHALL seguir sin usar `ORDEN_KANBAN` ni ningún orden personalizado --
mantiene el comportamiento de ordenamiento que tiene hoy, sin cambios.

#### Scenario: Ver la sección Archivados después de este cambio
- **WHEN** el usuario abre la sección "Archivados" de `/abm/misTareas`
- **THEN** el orden de las tarjetas mostradas es el mismo que antes de este cambio, sin verse afectado por
  `ORDEN_KANBAN`
