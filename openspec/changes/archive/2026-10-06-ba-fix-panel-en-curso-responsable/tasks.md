## 1. Evento JS existente

- [x] 1.1 `recargarTareas()` (`eventos/170421183-FORM_SCRIPTS.js`, línea ~823-895) calcula
      `activasPanelEnCurso`: intersecta las tareas activas de `GET_ACTUAL_HORARIOS_DES` contra los
      `COD_ASIGNACION_JK3` presentes en `listaGeneral` (`GET_ASIGNACION_DESARROLLADORES`, ya filtrada
      por `IN_COD_DESARROLLADOR_RESP`) cuando `codDesarrolladorRespFiltro` tiene valor, y usa ese
      subconjunto para poblar `mapaActivas`/el push de descansos a `listaGeneral` que arma las
      tarjetas de la columna kanban **EN_CURSO** (el panel "En curso" real — ver corrección de
      alcance de la tercera iteración en proposal.md/design.md). `grillaAsigActivas` (panel
      "reemplazo" del modal `modal-iniciar`, sin relación con el ticket) vuelve a pintarse siempre
      con la lista completa sin filtrar. `window.tareasActivasLista`/`tareaActiva` siguen sin
      filtrar. Verificado en vivo con Claude in Chrome contra DESARROLLO (logueado como USUARIOPRO,
      filtrando por responsable FLEHMANN): la columna EN_CURSO queda vacía (correcto, FLEHMANN no
      tiene ninguna tarea activa cuyo responsable oficial sea él) y, sin filtro, vuelve a mostrar las
      7 entradas activas reales (incluida la tarea real de FLEHMANN #D-6178 y descansos de otros
      desarrolladores) — sin regresión.
- [x] 1.2 Correr `compilar_y_previsualizar` (obligatorio incluso al editar un evento `.js` ya
      existente) y confirmar `exitoso: true`. Corrido dos veces en esta sesión: una tras la primera
      iteración del fix (ya implementada al tomar la task) y otra tras la corrección de alcance de la
      tercera iteración. Verificado completado: ambas respuestas de la tool con `exitoso: true`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Agregar en `playwright/specs/misTareas.spec.js` un caso que, logueado como admin, filtre
      el panel de filtros solo por "Desarrollador responsable" (`CONTROL_FORM_17042369`) con un
      responsable que tenga una tarea en curso de otro desarrollador, y verifique que la columna
      kanban **EN_CURSO** (el panel "En curso" real — no `grillaAsigActivas`, ver nota de alcance en
      proposal.md/design.md) muestra únicamente la tarjeta de ese responsable y no las de otros
      desarrolladores. Implementado con mock determinístico de `GET_ACTUAL_HORARIOS_DES`/
      `GET_ASIGNACION_DESARROLLADORES` (fixture propio con entradas `ES_DESCANSO: 1`, mismo patrón
      que `frame_medios_cobros.spec.js`) en vez de depender de datos reales en vivo. Reescrito tras
      la corrección de alcance (la primera versión del test validaba `grillaAsigActivas`, el control
      equivocado). Verificar completado: `npm test -- specs/misTareas.spec.js` pasa para este caso.
      Corrido: pasa.
- [x] 2.2 Agregar un caso que filtre solo por "Desarrollador" (`CONTROL_FORM_17042370`) y verifique
      que la columna kanban EN_CURSO sigue mostrando únicamente la tarjeta de ese desarrollador
      (regresión del comportamiento ya existente, sin cambios). Reescrito tras la corrección de
      alcance. Verificar completado: el test pasa. Corrido: pasa.
- [x] 2.3 Agregar un caso sin ningún filtro de desarrollador aplicado que verifique que la columna
      kanban EN_CURSO sigue mostrando las entradas activas de todos los desarrolladores. Reescrito
      tras la corrección de alcance. Verificar completado: el test pasa. Corrido: pasa.

## 3. Verificación manual

- [x] 3.1 Pedir al desarrollador que confirme manualmente (captura o descripción explícita) el
      caso de ambos filtros aplicados a la vez (Desarrollador Y Desarrollador Responsable
      seleccionados simultáneamente, ver spec.md "Ambos filtros de desarrollador aplicados
      simultáneamente") contra la instancia real, ya que depende de datos en vivo de
      `HORARIOS_DESARROLLADORES`/`ASIGNACION_JK3` difíciles de fijar de forma determinística en un
      spec de Playwright. Verificar completado: confirmación explícita del desarrollador registrada
      en el ticket/tarea. Confirmado por el desarrollador en esta sesión (2026-10-06): "ya verifiqué
      manualmente, aprobado".
