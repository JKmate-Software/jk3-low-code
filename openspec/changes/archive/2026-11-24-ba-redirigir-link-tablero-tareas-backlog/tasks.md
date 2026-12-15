## 1. Combo: exponer COD_DESARROLLADOR

- [x] 1.1 Extender el `DATASET` de `COMBO_DESARROLLADOR` (170772709) con `D.COD_DESARROLLADOR` vía
  `modificar_control`, manteniendo `CAMPO_CLAVE_DATASET = COD_USUARIO` y
  `CAMPO_DESC_DATASET = ALIAS` sin cambios, y verificar con `compilar_y_previsualizar` (exitoso:
  true) + lectura fresca de `form.json` que la columna nueva está en el `DATASET`.
- [x] 1.2 Confirmar, inspeccionando el widget JKSEARCH compilado de este formulario, cómo acceder a
  la columna `COD_DESARROLLADOR` del item seleccionado dentro de
  `eventos/170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js` (ver design.md, Decisions) — si
  el mecanismo no expone columnas extra del dataset, volver a design.md antes de seguir con la
  tarea 2.
  - Resuelto vía tarea de desarrollador #6913 (BAUTISTAR), no vía el mecanismo originalmente
    planeado: en vez de leer una columna extra del dataset desde el handler `ONSELECTITEM`
    (que efectivamente no expone nada más que `value,text,framepadre`, confirmado en
    `skills/esquema-eventos.json`/`skills/api/api-selectores.md`), se unificó el dominio del
    combo completo: `CAMPO_CLAVE_DATASET` de `COMBO_DESARROLLADOR` (170772709) pasó de
    `COD_USUARIO` a `COD_DESARROLLADOR` (y los 5 procedures `*_DASH_X_DES` + 
    `PROC_LIST_HORAS_AGENDA_SEM` ahora reciben `P_COD_DESARROLLADOR`). Con esto, `value` en
    `ONSELECTITEM` ya es directamente `COD_DESARROLLADOR` y `text` es el `ALIAS` -- no hace
    falta ninguna lectura adicional del dataset.

## 2. Link "Ver en el tablero de tareas"

- [x] 2.1 En `eventos/170771187-FORM_SCRIPTS.js`, agregar una función
  `actualizarLinkTableroTareas(codDesarrollador, nombreDesarrollador)` que, solo cuando
  `_usuario.ES_ADMIN == 1`, setea el `href` de `#link-ver-tablero-tareas` a
  `/abm/misTareas?desarrollador=<codDesarrollador>&desarrolladorNombre=<nombreDesarrollador>`
  (nombre con `encodeURIComponent`), y deja el `href` en `/abm/misTareas` sin query string para
  cualquier otro caso.
- [x] 2.2 Invocar `actualizarLinkTableroTareas(...)` desde `eventos/170771187-FORM_onLoad.js` (con
  `_cod_desarrollador`/`_usuario.ALIAS` del usuario de sesión -- tras la unificación de tarea
  #6913, el dashboard ya usa el global `_cod_desarrollador`, no `_usuario.COD_DESARROLLADOR`) y
  desde `eventos/170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js` (con `value`/`text`
  directamente, ver tarea 1.2), y verificado con `compilar_y_previsualizar` (exitoso: true) +
  lectura fresca de `form.html`/los `.js` de eventos.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar/crear `playwright/specs/dashboardDetallexDesarrollador.spec.js` con un caso:
  logueado como admin, seleccionar en `COMBO_DESARROLLADOR` un desarrollador distinto al propio y
  verificar que el `href` de `#link-ver-tablero-tareas` queda en
  `/abm/misTareas?desarrollador=<cod>&desarrolladorNombre=<nombre>` con el `COD_DESARROLLADOR`
  correcto (no el `COD_USUARIO`).
  - También se actualizó la aserción existente de "carga inicial: panel Sus tareas del backlog"
    (ya esperaba `href="/abm/misTareas"` sin filtro) para reflejar que, siendo admin, el link
    también sale con el filtro desde la carga inicial (propio desarrollador de sesión).
  - Confirmado con `npm test -- specs/dashboardDetallexDesarrollador.spec.js -g "..."` (solo los
    3 tests nuevos/modificados): 3 passed.
- [x] 3.2 Agregar un caso logueado como no-admin que verifique que `#link-ver-tablero-tareas` sigue
  apuntando a `/abm/misTareas` sin ningún parámetro de query string.
  - Nota de entorno: `playwright/local/CREAR.json` tenía el admin de prueba de este formulario
    desactualizado (`DEV-ZALOVCS`) -- el desarrollador lo corrigió a `BAUTISTAR`/`YANINAN`
    (admin/no-admin reales para este formulario) durante esta sesión; los asserts de los tests
    nuevos se ajustaron a esos usuarios reales.
