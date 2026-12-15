## Pivote: eliminación de la funcionalidad en vez de corrección

Durante la implementación se aplicó el fix de las tasks 2.x/3.x (map
`ultimaConfirmacionInactividadPorTarea` + `debeAlertarInactividad`) y se verificó con Playwright.
Al probarlo en la instancia real, el desarrollador reportó que la alerta seguía apareciendo, y al
precisar el síntoma surgió que el criterio de aceptación real no coincidía con el documentado en
`design.md`/`specs/`: la alerta no debe poder dispararse hasta que transcurran 180 minutos **desde
que se cargó el formulario**, sin importar hace cuánto estaba `EN_CURSO` la tarea -- no 180 minutos
desde `HORARIO_INICIO` (que es lo que proposal.md/design.md describían). Corregir esto exigía
cambiar la base del cálculo, un cambio de comportamiento distinto al documentado.

Ante esto, el desarrollador decidió directamente invocar la contingencia ya prevista en
`proposal.md` ("si no es viable corregirla de forma confiable, evaluar eliminar la funcionalidad
completa") y pidió eliminar el timer + evento por completo, sin dejarlo comentado. Las tasks 2.x y
3.x quedan marcadas como superadas (el código que verificaban ya no existe); se agrega la sección 5
con el trabajo de eliminación efectivamente realizado. **Pendiente:** sincronizar
`proposal.md`/`design.md`/`specs/` con este pivote (vía `openspec-update-change`) antes de archivar
el change -- no se hizo en esta sesión, solo el código y los tests.

## 1. Investigación previa

- [x] 1.1 Confirmar si `FORM_ONLOAD` de `170421183-misTareas` se reejecuta al volver de otra pestaña
      del navegador (y si eso reinicia el estado de confirmaciones), revisando el comportamiento real
      reportado en la tarea JKmate #7034 y, si hace falta, agregando `console.log` temporales para
      verificar en el entorno de desarrollo -- documentar la conclusión en un comentario del propio
      evento o en el mensaje de cierre de la tarea.
      **Conclusión:** no se reejecuta. El único listener de `visibilitychange` de
      `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (`reconectarCampanaNotificaciones`) solo
      reconecta la campana de notificaciones -- no dispara `FORM_ONLOAD` ni recarga la página. Esta
      conclusión sigue siendo válida aunque el resto de la investigación haya quedado sin efecto por
      el pivote a eliminación.

## 2. Corrección en `170421183-FORM_SCRIPTS.js` (SUPERADO -- ver pivote arriba)

- [x] ~~2.1 Declarar el map `ultimaConfirmacionInactividadPorTarea`...~~
- [x] ~~2.2 Encapsular `debeAlertarInactividad(tarea)`...~~
- [x] ~~2.3 Registrar la confirmación en el callback de "Sí"...~~
- [x] ~~2.4 Ajustar `onLoad` si hiciera falta...~~
- [x] ~~2.5 Compilar y verificar el fix...~~

Implementadas y verificadas (`compilar_y_previsualizar` con `exitoso: true`, relectura en frío
confirmando el código), pero el fix no resolvía el criterio real (ver pivote) y todo este código fue
eliminado en la sección 5 -- no queda rastro en `170421183-FORM_SCRIPTS.js`.

## 3. Testing automatizado (Playwright) (SUPERADO -- ver pivote arriba)

- [x] ~~3.1 Revisar/crear `playwright/specs/misTareas.spec.js`...~~
- [x] ~~3.2 Caso: tras "Sí" el siguiente tick no reabre el BSConfirm...~~
- [x] ~~3.3 Caso: volver de pestaña no reabre la alerta...~~

El spec ya existía y los dos casos nuevos (3.2/3.3) se agregaron y pasaron
(`npm test -- specs/misTareas.spec.js -g "antes de cumplir el umbral"`, 2 passed) contra el fix de
la sección 2 -- pero ese fix quedó superado por el pivote. Los 6 tests del describe completo
(`alerta de inactividad de tarea en curso...`, los 4 originales del feature #7020 + los 2 agregados
acá) se eliminaron en la sección 5 junto con el código que testeaban.

## 5. Eliminación completa de la funcionalidad (misTareas/alerta-inactividad-tarea-en-curso)

- [x] 5.1 Eliminar de `170421183-FORM_SCRIPTS.js` el bloque completo "ALERTA DE INACTIVIDAD EN TAREA
      EN CURSO": constante `UMBRAL_INACTIVIDAD_TAREA_MINUTOS`, variables `alertaInactividadId`/
      `tareaConAlertaInactividadAbierta`/`ultimaConfirmacionInactividadPorTarea`, y las funciones
      `iniciarTimerInactividad`, `detenerTimerInactividad`, `debeAlertarInactividad`,
      `evaluarInactividadTareaEnCurso`, `abrirModalDetenerPorInactividad` -- sin dejar nada
      comentado.
- [x] 5.2 Eliminar la llamada `iniciarTimerInactividad();` (y su comentario) de
      `170421183-FORM_ONLOAD.js`.
- [x] 5.3 Eliminar la llamada `detenerTimerInactividad();` (y su comentario) de
      `170421183-FORM_onUnload.js`.
- [x] 5.4 Eliminar de `playwright/specs/misTareas.spec.js` el describe completo `alerta de
      inactividad de tarea en curso (misTareas/alerta-inactividad-tarea-en-curso)` (6 tests) y el
      comentario de change que lo precedía, dejando intacto el describe siguiente (`edición manual de
      horas`, capability no afectada por este pivote).
- [x] 5.5 Compilar y previsualizar (`compilar_y_previsualizar`, `exitoso: true`) y releer en frío
      `170421183-FORM_SCRIPTS.js`/`FORM_ONLOAD.js`/`FORM_onUnload.js` confirmando que no quedan
      referencias a `inactividad` salvo el nombre histórico del change original
      (`ba-alerta-inactividad-edicion-horas-mistareas`, que también cubre la capability no afectada
      `edicion-manual-horas-tarea`).
- [x] 5.6 Correr `playwright/specs/misTareas.spec.js` completo (no solo -g) para confirmar que
      eliminar el describe no rompió nada del resto del spec (ninguna otra prueba dependía de
      `tareaConAlertaInactividadAbierta`/`evaluarInactividadTareaEnCurso`) -- confirmado por el
      desarrollador.
- [x] 5.7 Sincronizar `proposal.md`, `design.md` y `specs/misTareas/alerta-inactividad-tarea-en-curso/
      spec.md` con la decisión de eliminar (vía `openspec-update-change`), o directamente archivar el
      capability como removido. Hecho: delta spec corregido para marcar los 3 requirements como
      REMOVED, `.openspec.yaml` con `retire_capabilities: true`, y main spec
      `misTareas/alerta-inactividad-tarea-en-curso/spec.md` eliminado al sincronizar.

## 4. Verificación manual

- [x] 4.1 Verificación manual con el desarrollador: confirmar en la instancia real que, tras recargar
      el formulario, el `BSConfirm` de inactividad ya no aparece nunca (ni al cargar con una tarea
      `EN_CURSO` de larga data, ni en ningún tick posterior) -- reemplaza la verificación original
      (que asumía que la funcionalidad seguía existiendo corregida). Confirmado por el desarrollador.
