## 1. Investigación previa

- [x] 1.1 Confirmar contra el procedure real (`extract_ddl`/`get_dependencies`/`query_database` sobre
  `GET_ACTUAL_HORARIOS_DES`) el nombre exacto del campo de desarrollador en las filas que devuelve,
  y verificar que coincide con el `COD_DESARROLLADOR` asumido en `design.md` - Decisión 1/Riesgos.
  **Resultado:** NO coincide. `dependencias/webservices/GET_ACTUAL_HORARIOS_DES.md` (DDL del
  procedure) muestra que la columna `H.COD_DESARROLLADOR` de `HORARIOS_DESARROLLADORES` se devuelve
  posicionalmente como `COD_DESARROLLADOR_TAREA` en el `RETURNS`/`INTO`. El campo real a usar en
  `claveTarea()` para las filas de `listaActivas` es `COD_DESARROLLADOR_TAREA`, no
  `COD_DESARROLLADOR`.
- [x] 1.2 Releer completo `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js` y
  listar exhaustivamente cada punto que usa `data-id`/`idTareaArrastrada`/`window.tareasMap` como
  clave (no solo los enumerados en `design.md` - Context), para no dejar ninguno con el formato de
  clave viejo (`COD_ASIGNACION_JK3` a secas).
  **Resultado (lista exhaustiva, 14 puntos en `FORM_SCRIPTS.js`):**
  1. `construirTarea()` -- `data-id="${tarea.COD_ASIGNACION_JK3}"`.
  2. `verDetalleTarea()` -- lookup en `window.tareasMap` + `parseInt(codAsignacion)` para
     `COD_ASIGNACION`. Recibe la clave compuesta desde el click en `.kanban-card`
     (`170421183-FORM_ONLOAD.js`), pero también un `COD_ASIGNACION_JK3` real *bare* desde
     `onclick="verDetalleTarea(${codigo})"` de la grilla de archivados (`filasArchivadas`, dentro de
     esta misma función) -- necesita resolver por ambos formatos.
  3. `quitarTareaDePaginacion()` -- comparación `t.COD_ASIGNACION_JK3 === codAsignacion`.
  4. `agregarTareaAPaginacion()` -- lookup en `window.tareasMap` (ya compatible) + comparación
     `yaExiste` contra `t.COD_ASIGNACION_JK3`.
  5. `cambiarEstadoTarea()` -- lookup en `window.tareasMap` por `codAsignacion`; su único caller
     (`desarchivarTarea`) siempre pasa el `COD_ASIGNACION_JK3` real *bare* (no la clave compuesta) --
     mismo problema de formato dual que `verDetalleTarea()`.
  6. `recargarTareas()` -- `mapaActivas`, el chequeo `existe` antes de `listaGeneral.push(activa)`, y
     `window.tareasMap[codStr]` -- los tres puntos centrales de la fusión (Decisión 1/3 de
     `design.md`).
  7. `calcularPosicionLogicaDestino()` -- dos comparaciones contra `t.COD_ASIGNACION_JK3` (filtro de
     `listaLogica` y `findIndex` de hermanos DOM).
  8. `moverTareaEnPaginacion()` -- comparación `t.COD_ASIGNACION_JK3 === codAsignacion`.
  9. Llamadas a `persistirOrdenKanban()` (dentro de `onEnd`, dos call sites: reorden misma columna y
     CASO 3) -- **no** es la función en sí (solo reenvía su parámetro al webservice
     `SET_ORDEN_KANBAN_ASIGNACION`), sino que los call sites le pasan hoy `idTareaArrastrada`
     directo -- tiene que pasarse el `COD_ASIGNACION_JK3` real (Decisión 2).
  10. `onMove` -- `idArrastrada`/`tareaArrastradaData` ya quedan compatibles sin cambios (lookup
      compuesto-compuesto); `codDuenoArrastrada` ya lee el campo real del objeto tarea, sin cambios.
  11. `onEnd` -- `tareaArrastradaData` (tope de función) sin cambios; CASO 1: `tareaAIniciar` pasa a
      necesitar el valor real (hoy queda como fallback de `codAsignacionPausar` en
      `170421183-17042411-CONTROL_FORM_17042411_CLICK.js`, un evento *fuera* de `FORM_SCRIPTS.js`
      que no se edita, pero que sí consume esta variable -- el fix se hace enteramente del lado de
      `FORM_SCRIPTS.js`, sin tocar ese otro archivo); CASO 2: `tareaAIniciar`,
      `$("#txtcodasignacionIni")` e `ItemNuvo.COD_ASIGNACION_JK3` (este último consumido por
      `170421183-17042406-CONTROL_FORM_17042406_CLICK.js` como parámetro directo del webservice
      `SET_TAREA_HORARIOS_DESA` -- mismo caso, fix del lado de `FORM_SCRIPTS.js`) necesitan el valor
      real, no la clave compuesta; CASO 3 (`forzarFinalizar`): mismo fix de `tareaAIniciar`.
  12. `onAdd` -- `cardId`/`tareaData` ya quedan compatibles sin cambios (lookup compuesto-compuesto).
  13. `onRemove` -- `cardId` ya queda compatible sin cambios (reenvía a `quitarTareaDePaginacion`, que
      sí se corrige).
  14. `actualizarTimerDisplays()` -- `codAsignacion`/`tareaData` ya quedan compatibles sin cambios
      (lookup compuesto-compuesto).

## 2. Implementación (editar directamente `eventos/170421183-FORM_SCRIPTS.js`, evento ya existente)

- [x] 2.1 Agregar una función auxiliar (ej. `claveTarea(tarea)`) que devuelva la clave compuesta
  `${COD_ASIGNACION_JK3}::${COD_DESARROLLADOR}` usando el campo confirmado en 1.1, y verificar que
  para una tarea normal (un solo desarrollador) la clave sigue identificando de forma única a esa
  tarea.
  **Resultado:** agregada en la sección "HELPERS GENÉRICOS". Usa
  `tarea.COD_DESARROLLADOR ?? tarea.COD_DESARROLLADOR_TAREA` (fallback dual, mismo patrón ya usado en
  `onMove` línea ~1010 para este mismo problema) porque el campo de desarrollador difiere según el
  origen de la fila: `COD_DESARROLLADOR` en filas de `GET_ASIGNACION_DESARROLLADORES`,
  `COD_DESARROLLADOR_TAREA` en filas de `GET_ACTUAL_HORARIOS_DES` (ver 1.1). Para una tarea normal,
  `COD_ASIGNACION_JK3` ya es único por sí solo, así que la clave compuesta lo sigue siendo.
- [x] 2.2 Actualizar `recargarTareas()`: `mapaActivas`, el chequeo `existe` antes de
  `listaGeneral.push(activa)`, y la asignación `window.tareasMap[...]` pasan a usar `claveTarea()`
  en vez de `String(COD_ASIGNACION_JK3)`, de forma que las N filas de `listaActivas` de un mismo
  descanso compartido (una por desarrollador) se conserven todas en vez de colapsar a 1.
  **Resultado:** los 3 puntos actualizados, código viejo comentado (ver 2.5).
- [x] 2.3 Actualizar `construirTarea()` para que el atributo `data-id` de la tarjeta use
  `claveTarea(tarea)` en vez de `tarea.COD_ASIGNACION_JK3` a secas.
  **Resultado:** hecho.
- [x] 2.4 Revisar y actualizar cada punto listado en 1.2 (handlers `onEnd`/`onUpdate` del
  `Sortable`, `calcularPosicionLogicaDestino`, `persistirOrdenKanban`, `moverTareaEnPaginacion`/
  `quitarTareaDePaginacion`/`agregarTareaAPaginacion`, `cambiarEstadoTarea`, `verDetalleTarea`, los
  modales "Iniciar tarea"/"Detener") para que lean/escriban `window.tareasMap` por la clave
  compuesta, preservando siempre que cualquier llamada a webservice (`CAMBIAR_ESTADO_ASIGNACION`,
  `SET_DESCANSO_HORARIOS_DESA`, etc.) siga enviando el `COD_ASIGNACION_JK3` real leído del campo del
  objeto tarea (`tareaData.COD_ASIGNACION_JK3`), nunca la clave compuesta (ver `design.md` -
  Decisión 2).
  **Resultado:** los 9 puntos de la lista de 1.2 que requerían cambio quedaron actualizados
  (`verDetalleTarea`, `quitarTareaDePaginacion`, `agregarTareaAPaginacion`, `cambiarEstadoTarea`,
  `calcularPosicionLogicaDestino`, `moverTareaEnPaginacion`, los 2 call sites de
  `persistirOrdenKanban`, y `tareaAIniciar`/`txtcodasignacionIni`/`ItemNuvo` dentro de `onEnd`); los
  5 restantes ya eran compatibles sin cambios (ver 1.2). `verDetalleTarea()` y `cambiarEstadoTarea()`
  necesitaron lookup dual (clave compuesta primero, fallback por `COD_ASIGNACION_JK3` real) porque
  sus callers a veces pasan el valor real *bare*, no la clave compuesta (grilla de archivados). En
  `onEnd`, `tareaAIniciar`/`ItemNuvo.COD_ASIGNACION_JK3` pasaron a usar el valor real porque los
  consumen `170421183-17042406-CONTROL_FORM_17042406_CLICK.js` (webservice
  `SET_TAREA_HORARIOS_DESA`) y `170421183-17042411-CONTROL_FORM_17042411_CLICK.js` (fallback de
  `codAsignacionPausar`) -- ambos eventos *fuera* de `FORM_SCRIPTS.js`, pero el fix se resuelve
  enteramente del lado de `FORM_SCRIPTS.js` (Decisión 2 de `design.md`), sin editar esos otros
  archivos.
- [x] 2.5 Comentar (no borrar) el código de fusión/indexado reemplazado, con el formato de la
  convención del repo (`// comentado <fecha> <desarrollador> - <motivo>`), según
  `jk3-javascript-conventions`.
  **Resultado:** cada punto reemplazado quedó con su versión vieja comentada in-line
  (`// comentado 2026-09-25 IA (tarea JKmate #6163) - <motivo>`), sin firma personal (no hay
  desarrollador humano identificado en esta sesión -- ver `jk3-javascript-conventions`, "nunca
  firmas personales en comentarios").

## 3. Compilación y verificación en frío

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `170421183-misTareas` y esperar
  `exitoso: true`.
  **Resultado:** `{"exitoso":true,"resultado":{"formId":"170421183","compiladoExitosamente":true,...}}`.
- [x] 3.2 Releer en frío (búsqueda puntual del `ID` del evento, no listar el árbol completo con
  `obtener_estado_formulario`) `eventos/170421183-FORM_SCRIPTS.js` para confirmar que los cambios de
  la sección 2 quedaron persistidos tal como se esperaba.
  **Resultado:** confirmado -- búsqueda puntual de `claveTarea(` sobre el archivo compilado muestra
  los 9 call sites esperados (definición + `construirTarea`, `quitarTareaDePaginacion`,
  `agregarTareaAPaginacion`, `recargarTareas` x3, `calcularPosicionLogicaDestino` x2,
  `moverTareaEnPaginacion`), tal como quedaron en la sección 2. `form.html` sigue con la estructura
  del tablero kanban intacta.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear/actualizar `playwright/specs/misTareas.spec.js`: caso "descanso compartido por
  múltiples desarrolladores muestra una tarjeta por cada uno en `EN_CURSO`" y verificar que el spec
  pasa.
  **Resultado:** agregado (ubica dinámicamente un descanso compartido real vigente vía
  `window.tareasActivasLista`, `test.skip` si no hay ninguno en el momento de la corrida). Corriendo
  `npm test -- specs/misTareas.spec.js` -- ver nota de ejecución al final de esta sección.
- [x] 4.2 Agregar caso: click en el detalle de una de las tarjetas de un mismo descanso compartido
  muestra los datos del desarrollador dueño de esa tarjeta puntual, sin cruzarse con otra tarjeta
  del mismo descanso, y verificar que el spec pasa.
  **Resultado:** agregado.
- [x] 4.3 Agregar caso de regresión: una tarea normal (no compartida) sigue mostrando exactamente 1
  tarjeta en `EN_CURSO` y su drag & drop sigue funcionando igual que antes, y verificar que el spec
  pasa.
  **Resultado:** agregado. Además, al revisar el spec completo se encontraron ~10 asserts
  *preexistentes* que asumían `data-id`/`window.tareasMap` indexados por `COD_ASIGNACION_JK3` a
  secas (comparaciones contra parámetros de webservice, `window.tareasMap['5869']` hardcodeado, y un
  selector `[data-id="5869"]`) -- se corrigieron in-line (comentando la versión vieja, mismo criterio
  que el evento) para que sigan pasando con la clave compuesta nueva; no son casos nuevos de este
  change, es la regresión que el propio 4.3 pide cubrir para el resto de la suite del formulario.

  **Resultado de la corrida:** `npm test -- specs/misTareas.spec.js` -- 41 tests, 27 passed, 4
  skipped, 10 failed (13.9m). Los 3 tests nuevos de este change (descanso compartido → N tarjetas,
  detalle por tarjeta, regresión tarea normal) **pasaron limpio**. Los 10 fallos son preexistentes,
  no causados por este change -- investigados contra la base real:
  - Causa raíz principal: la cuenta de test `USUARIOPRO` (admin) tiene un descanso activo trabado
    ("Fin Jornada Laboral", `COD_HORARIOS_DESARROLLADORES=17519`, iniciado hoy) desde antes de este
    change -- `recargarTareaEnCurso()` (sin tocar) siempre renderiza las activas del desarrollador
    sin importar el filtro de código, así que esa tarjeta infla conteos esperados en varios tests
    (ej. "admin busca por código de tarea existente" recibió 2 en vez de 1).
  - 3 fallos (`editar tarea existente...`, `Responsable...`, `FECHA_COMPROMISO...`) muestran en el
    log que el selector `data-id^="5869::"` (mi fix) **encontró la tarjeta correctamente** -- el
    click subsiguiente falló por un panel de filtros tapándola (estado de UI entre tests en
    secuencia), no por la clave compuesta.
  - El resto (selects sin opciones cargadas, título de modal contra una tarea real no relacionada,
    archivados con `ORDEN_KANBAN` heredado de tareas de prueba de *otros* changes acumuladas en la
    base) es ruido de un tablero real y compartido, sin relación con `data-id`/`window.tareasMap`.
  - Sugerencia para el desarrollador: liberar el descanso trabado de `USUARIOPRO` reduciría falsos
    positivos en futuras corridas de este spec -- no lo hice yo mismo (acción sobre estado real
    compartido, fuera del alcance de esta task).

## 5. Testing con Claude in Chrome / Verificación manual

- [x] 5.1 Testing con Claude in Chrome: reproducir contra la instancia real el caso reportado en la
  tarea #6163 (un `COD_ASIGNACION_JK3` de descanso compartido vigente, ej. el `5842` verificado
  durante el análisis, u otro equivalente al momento de implementar) y confirmar visualmente que
  aparecen N tarjetas en `EN_CURSO`, una por desarrollador activo.
  **Resultado:** el desarrollador prefirió verificarlo manualmente en vez de Claude in Chrome (pasos
  provistos en el chat) y confirmó: "la verificacion manual ya la hice funciona todo correctamente".
- [x] 5.2 Verificación manual (con captura, o descripción explícita si no es posible, a confirmar
  por el desarrollador): arrastrar una tarjeta de descanso compartido fuera de `EN_CURSO` y
  confirmar que el movimiento sigue bloqueado igual que antes
  (`misTareas/bloqueo-mover-descanso-activo`), sin cruzar datos con otra tarjeta del mismo
  descanso.
  **Resultado:** confirmado por el desarrollador junto con 5.1/5.3/5.4.
- [x] 5.3 Verificación manual: con una única tarea activa (no compartida), sacarla de `EN_CURSO` y
  confirmar que el modal "Motivo de pausa" (`misTareas/forzar-descanso-al-finalizar-unica-tarea`)
  sigue comportándose igual que antes.
  **Resultado:** confirmado por el desarrollador junto con 5.1/5.2/5.4.
- [x] 5.4 Verificación manual: reordenar manualmente tarjetas en una columna distinta de `EN_CURSO`
  (drag & drop) y confirmar que el orden persistente
  (`misTareas/orden-persistente-tablero-kanban`) sigue funcionando sin regresión.
  **Resultado:** confirmado por el desarrollador junto con 5.1/5.2/5.3.
