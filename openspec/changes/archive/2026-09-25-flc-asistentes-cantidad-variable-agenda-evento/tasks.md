## 1. Modal HTML (control `CONTROL_CALENDARIO_MODAL`)

- [x] 1.1 Releer en frío el `TEXTO` actual de `CONTROL_CALENDARIO_MODAL` (`obtener_estado_formulario`,
      dado que este checkout local no proyecta el HTML actualizado) antes de escribir el reemplazo,
      para no perder ningún estilo/atributo existente fuera de la fila de asistentes.
- [x] 1.2 `modificar_control` sobre `CONTROL_CALENDARIO_MODAL` (propiedad `TEXTO`): quitar las 2
      columnas `col-md-4` de `ddlAsistente1`/`ddlAsistente2` y agregar en su lugar un contenedor
      vacío `#asistentesContainer` + botón `#btnAgregarAsistente` ("+ Agregar asistente"), con
      layout `RESPONSIVE`/clases Bootstrap (sin estilos en línea ni anchos fijos) — ver
      `design.md`, Decisión 1.
- [x] 1.3 `compilar_y_previsualizar` y verificar en frío (`obtener_estado_formulario`, ver
      `design.md` → Riesgos) que el `TEXTO` compilado trae `#asistentesContainer`/
      `#btnAgregarAsistente` y ya no trae `ddlAsistente1`/`ddlAsistente2`.

## 2. Eventos JS (`FORM_onLoad` / `FORM_SCRIPTS`)

- [x] 2.1 Releer el código real actual de `FORM_onLoad` y `FORM_SCRIPTS` (no asumir el contenido de
      `design.md` — ver Riesgos) y localizar puntualmente: el armado de `P_AGENDAS`/`P_ASISTENTES`,
      la precarga desde `PROC_GET_EVENTO_ASISTENTES` al editar, y la validación que rechaza un 4to
      asistente. Confirmar en qué evento vive cada pieza (se espera que las 3 estén en
      `FORM_SCRIPTS`, siguiendo el patrón del change anterior — no asumirlo sin confirmar).
      **Hallazgo**: `FORM_onLoad` (evento `onLoad`) está vacío a propósito (comentario explícito: la
      lógica se movió a `SCRIPTS` por una condición de carrera con FullCalendar). Las 3 piezas viven
      en `SCRIPTS` (`COD_TIPO_EVENTO` 1030 — el nombre real del evento en `crear_evento_formulario` es
      `SCRIPTS`, no `FORM_SCRIPTS`; ese era solo el alias interno usado en `design.md`/`tasks.md`).
      Leído vía `query_database` sobre `PROCESOS_SISTEMAS_EVENTOS` (el checkout no tenía
      `eventos/eventos.json` proyectado). **No existe ninguna validación que rechace explícitamente un
      4to asistente** — el tope de 2 era puramente estructural (solo había 2 `<select>` fijos). Esto
      hace no-op a la task 2.5 tal como estaba redactada.
- [x] 2.2 Escribir `agregarFilaAsistente(codAgendaPreseleccionada)`: inyecta una fila con la
      plantilla de marcador `[OPCIONES]` + `.replace()` (jQuery, `design.md` Decisión 1) reutilizando
      el HTML de `<option>` ya cacheado para `ddlAgendaPrincipal`; y bindear una sola vez el click de
      `#btnAgregarAsistente` y el listener delegado de `.btnQuitarAsistente` sobre
      `#asistentesContainer` (`design.md` Decisión 2).
- [x] 2.3 Generalizar el armado de `P_AGENDAS` (para `PROC_CHECK_DISPONIB_AGENDAS`) y `P_ASISTENTES`
      (para `PROC_INS_EVENTO_ASISTENTES`) para iterar `$('#asistentesContainer .ddlAsistenteDinamico')`
      en vez de leer `ddlAsistente1`/`ddlAsistente2` por nombre fijo, descartando filas en "Sin
      asistente" (`design.md` Decisión 3). Mantener una sola llamada a cada procedure por guardado,
      sin importar cuántas filas haya. También se generalizaron a N filas las 2 validaciones
      existentes sobre los asistentes (no repetir la misma agenda dos veces; un asistente no puede
      ser la misma agenda que la principal) — ya existían para 2 combos fijos, se preservó su alcance.
- [x] 2.4 Generalizar la precarga desde `PROC_GET_EVENTO_ASISTENTES` al editar: limpiar
      `#asistentesContainer` y llamar a `agregarFilaAsistente(codAgenda)` una vez por cada fila
      devuelta que no sea la agenda principal, sin tope de 2 (`design.md` Decisión 4).
- [x] 2.5 Eliminar la validación cliente que hoy rechaza explícitamente un 4to asistente, sin
      reemplazarla por ningún otro tope numérico (`design.md` Decisión 5). **No-op**: confirmado en
      2.1 que esa validación explícita no existe en el código real — el tope de 2 lo daba únicamente
      la existencia de solo 2 `<select>` fijos, ya eliminados en la sección 1. No había nada que
      remover acá.
- [x] 2.6 Aplicar el código resultante de 2.2-2.5 con `crear_evento_formulario` sobre el/los evento(s)
      tocados, usando el mismo nombre que ya tienen (`FORM_onLoad`/`FORM_SCRIPTS`) para actualizar en
      el lugar sin duplicar el evento. Aplicado sobre `SCRIPTS` (nombre real del evento 1030).
- [x] 2.7 `compilar_y_previsualizar` y verificar en frío (`obtener_estado_formulario`) que el modal
      renderizado permite agregar/quitar filas y que el guardado sigue armando los CSV esperados.

## 3. Testing automatizado (Playwright)

- [ ] 3.1 Actualizar `playwright/specs/agendaEventoTickets.spec.js`: reemplazar las referencias
      actuales a `#ddlAsistente1`/`#ddlAsistente2` por el flujo nuevo (click en
      `#btnAgregarAsistente` una vez por asistente a agregar, seleccionar en el
      `.ddlAsistenteDinamico` recién agregado) en los tests "alta de evento con 2 asistentes",
      "intento de guardar con un asistente sin disponibilidad" y "edición de un evento existente".
      **Código ya editado** (los 3 tests usan el flujo nuevo, más un helper `guardarEvento()` que
      reintenta con la fecha corrida +1 día si `PROC_CHECK_DISPONIB_AGENDAS` rechaza por agenda
      ocupada, y cierra el `BSAlert()` de éxito que antes quedaba tapando la pantalla).
      **BLOQUEADO, no se pudo verificar en 3 corridas (2026-09-25)**:
      1. 1ra corrida: 4/9 fallan por choque de celda con eventos previos + `BSAlert` de éxito sin
         cerrar tapando la pantalla.
      2. Tras limpieza manual del desarrollador + fix de reintento/cierre de alerta: mismos 4 tests
         siguen fallando, pero por causas más profundas expuestas por el propio fix (el reintento
         corrió la fecha del evento fuera de la semana visible del calendario del asistente, y cada
         corrida deja nuevos eventos que la siguiente corrida vuelve a chocar).
      **Diagnóstico final**: el spec depende de índices fijos (`nth(15)`, `nth(35)`, etc.) de celdas
      de un calendario real (agenda de FRANCO en DESARROLLO) sin ningún mecanismo de limpieza de
      datos entre corridas — cada corrida exitosa dejaba eventos nuevos que la corrida siguiente volvía
      a chocar. Es una fragilidad de diseño del harness de Playwright, preexistente a este change (no
      relacionada con la lógica de `SCRIPTS` que sí se verificó funcionando correctamente vía Claude
      in Chrome — ver 4.1). **Decisión del desarrollador (2026-09-25): archivar el change igual,
      dejando esta verificación automatizada pendiente para resolver con más tiempo** (requeriría un
      rediseño del spec, ej. fechas lejanas únicas por test en vez de celdas fijas de la semana
      actual — fuera de alcance de este change).
- [ ] 3.2 Agregar un test nuevo que agrega más de 2 asistentes (ej. 3) a un evento nuevo y confirma
      que se graban las N+1 filas correspondientes en `EVENTOS_USUARIOS` — cubre el escenario
      "Coordinador agrega varios asistentes a un evento nuevo" de
      `specs/agenda_evento_tickets/asistentes-multiples/spec.md`. **Test ya agregado**
      ("alta de evento con más de 2 asistentes: no hay tope de cantidad") — verifica las N filas
      indirectamente reabriendo el evento para editar (el harness no tiene acceso a BD, mismo criterio
      que la NOTA ya existente en el spec para el caso de `COD_RECLAMO`). Mismo bloqueo que 3.1 —
      escenario ya verificado funcionando de forma manual (ver 4.1, guardado real con 3 asistentes
      confirmado en `EVENTOS`/`EVENTOS_USUARIOS` vía `query_database`).
- [ ] 3.3 Confirmar que el caso de guardar solo con la agenda principal (sin agregar ninguna fila de
      asistente) sigue pasando sin cambios — cubre el escenario "Guardar un evento sin ningún
      asistente sigue funcionando". No requirió cambios de código (el primer guardado del test
      "intento de guardar con un asistente sin disponibilidad" ya ejercita exactamente este flujo, sin
      referencias a los selectores viejos). Mismo bloqueo que 3.1 para confirmar por Playwright.

## 4. Testing con Claude in Chrome

- [x] 4.1 Ejercitar interactivamente contra la instancia local, antes de fijar los casos en
      Playwright: abrir el modal, agregar y quitar filas de asistente (incluido pasar de 2 a 4+ filas
      y volver a 0), y confirmar que el layout responsive no se rompe con varias filas agregadas.
      Verificado con Claude in Chrome contra DESARROLLO logueado como FRANCO (coordinador): agregar
      hasta 5 filas sin romper el layout (scroll dentro del modal-body), "Quitar" funciona fila por
      fila, guardar un evento nuevo con 3 asistentes (YANINAN/ANDRES JKMT/DIEGO JKMT) creó
      correctamente las 4 filas esperadas en `EVENTOS` (principal + 3, cada una con
      `COD_EVENTO_PRINCIPAL` apuntando a la principal) y sus vínculos en `EVENTOS_USUARIOS`
      (confirmado por `query_database`), reabrir ese evento para editar precargó las 3 filas de
      asistente sin tope, y volver de 2 filas a 0 deja el modal en el mismo estado que al abrir uno
      nuevo. Sin errores de consola atribuibles al `SCRIPTS` de este formulario (los 3 mensajes
      observados son de scripts de plataforma ajenos: `cMapJKMT.js`/`apiJKMT.js`). Queda un evento de
      prueba ("TEST QA - Prueba N asistentes", `COD_EVENTO` 41, marcado interno) en la agenda de
      FRANCO en la instancia DESARROLLO — no se borró porque implica un DELETE directo contra la
      base; a confirmar con el desarrollador si se elimina.

## 5. Verificación manual

- [ ] 5.1 Confirmar visualmente (captura o descripción explícita del desarrollador) que el modal se
      ve prolijo con varias filas de asistente agregadas (scroll dentro del `modal-body`, sin
      desbordar el layout) — no cubierto por Playwright. **Ya observado por el agente vía capturas de
      Claude in Chrome en 4.1** (hasta 5 filas, scroll dentro del modal-body, sin desbordar) — queda
      sin marcar porque la regla del repo exige confirmación explícita del desarrollador, no
      autoevaluación del agente.
