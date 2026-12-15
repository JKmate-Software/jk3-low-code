## 1. Wrap por palabra de la columna Nombre en GRID_TAREAS_COLUMNA

- [x] 1.1 Inspeccionar en `form.json` (o `obtener_estado_formulario` si no está montado el VFS) la
  definición actual de la columna `CONTROL_GRID_170772632_2` (`NOMBRE_ASIGNACION`) y aplicar, con
  `modificar_columna_grilla`, el estilo de wrap por palabra completa (sin cortar palabras, sin
  aumentar el alto de fila respecto al actual) manteniendo `RESPONSIVE col-md-2` sin cambios.

  Nota de implementación: `modificar_columna_grilla` no expone ninguna propiedad de CSS/estilo por
  columna (confirmado contra `skills/esquema-propiedades.json` y el esquema real de `COLUMNAS` en
  `form.json` — solo `TITULO/CAMPO/EDITABLE/OCULTA/POSICION/ORDEN/etc`, sin `CLASE` a nivel columna).
  Se usó el "equivalente de CSS de celda" que ya anticipa el proposal (sección Impact): el wrap se
  aplicó como regla CSS scoped `#GRID_TAREAS_COLUMNA table tbody tr td:nth-child(3)` (3ra columna:
  SEL, Tarea, Nombre) dentro del HTMLBOX `CSS_AJUSTES_MISTAREAS` (170772588) que ya centraliza todo
  el CSS propio de este formulario — mismo mecanismo que ya usa este formulario para la celda
  `nth-child(2)` (Tarea) y la columna `nth-child(7)` (Desarrollador).

  Iteración (verificada en vivo con Claude in Chrome, a pedido del desarrollador, contra la
  instancia local `:19090`): varias rondas de ajuste antes de cerrar la task, cada una detectada
  visualmente y corregida en el momento:
  1. Un valor en `px` (160px, luego 260px) es relativo al diseño, no a la pantalla real — a pedido
     del desarrollador se cambió a `max-width: 15vw` (relativo al viewport).
  2. `overflow:hidden` + `-webkit-line-clamp` aplicado directo sobre el `<td>` dejaba un artefacto
     visual (se asomaba un resto de la línea siguiente sin recortar) — el recorte de celdas de
     tabla es poco confiable en Chrome. Se corrigió envolviendo `NOMBRE_ASIGNACION` en un `<div
     class="celda-nombre-tarea">` propio (mismo patrón que ya usa este formulario para
     `COD_ASIGNACION_JK3`/`AVANCE_HORAS` en `abrirModalTareasColumna`, `FORM_SCRIPTS.js`).
  3. **Decisión explícita del desarrollador que cambia el requirement original**: el texto NUNCA
     debe truncarse con "..." — si no entra en 2-3 líneas, la fila debe crecer lo que haga falta
     para mostrarlo completo (en vez de "priorizar no romper el layout" como decía la redacción
     original del spec). Se quitó por completo `-webkit-line-clamp`/`overflow:hidden`: la celda solo
     retiene `word-break: break-word` para el wrap por palabra, sin ningún límite de líneas ni
     recorte. `specs/misTareas/modal-detalle-columna-tablero/spec.md` se actualizó para reflejar
     esta decisión (ver ADDED Requirements, escenario reescrito).
  4. **Bug de reapertura detectado y corregido** (reportado por el desarrollador: "funciona la
     primera vez, pero si lo vuelvo a abrir se rompe"): confirmado en vivo que DataTables recalcula
     el ancho de columna (`columns.adjust()`, ya presente en `abrirModalTareasColumna`) con un valor
     mucho más angosto la 2da vez que se abre la misma columna (85px vs ~235px en la 1ra apertura),
     angostando "Nombre" de forma inconsistente — bug de la librería DataTables, no de este form.
     Corregido fijando `width`/`max-width: 15vw !important` tanto en `thead th:nth-child(3)` como en
     `tbody td:nth-child(3)` (no solo en el `<td>` del body), para que ese recálculo no lo pise.
     Confirmado en vivo con 3 aperturas consecutivas (abrir/cerrar/reabrir ×2 tras un reload
     completo, sin reutilizar el parche de prueba) que el ancho se mantiene estable.
  5. Se agregó el escenario de regresión de reapertura al spec.md y un test de Playwright dedicado
     (ver sección 3).
- [x] 1.2 Compilar con `compilar_y_previsualizar` y verificar, con una lectura fresca de
  `form.json`/`form.html` (buscando puntualmente `CONTROL_GRID_170772632_2`), que el wrap quedó
  aplicado solo a esa columna.

## 2. Orden de la barra buscador/cantidad en GRID_TAREAS_COLUMNA

- [x] 2.1 Agregar/editar el CSS propio de `GRID_TAREAS_COLUMNA` (scoped a su contenedor, por ejemplo
  `#modal-tareas-columna`) para que `dataTables_filter` quede a la izquierda y `dataTables_length` a
  la derecha de la barra superior, sin modificar el markup compartido de DataTables ni el CSS de
  otras grillas del formulario (`GRID_ARCHIVADOS`, etc.).

  Nota de implementación: DataTables (bootstrap4) renderiza por defecto `dataTables_length` primero
  (izquierda) y `dataTables_filter` segundo (derecha) dentro de `.dataTables_wrapper > .row:first-
  child` (que ya es `display:flex` por Bootstrap). Se invirtió con `order` sobre los dos `div`
  columna de ese row (`div:first-child { order: 2 }`, `div:last-child { order: 1 }`), scoped con el
  selector `#GRID_TAREAS_COLUMNA .dataTables_wrapper > .row:first-child > ...` — no toca
  `GRID_ARCHIVADOS` ni el markup de DataTables. Agregado al mismo HTMLBOX `CSS_AJUSTES_MISTAREAS`.
- [x] 2.2 Compilar con `compilar_y_previsualizar` y confirmar, con una lectura fresca de
  `form.html`, que el CSS de reordenamiento quedó scoped a `GRID_TAREAS_COLUMNA` y que
  `GRID_ARCHIVADOS` no cambió su orden.

## 3. Wrap por palabra de la columna Empresa en GRID_TAREAS_COLUMNA

- [x] 3.1 Envolver `EMPRESA` (`RAZON_SOCIAL`) en un `<div class="celda-empresa-tarea">` propio
  (mismo patrón que `celda-nombre-tarea` para Nombre, ver `abrirModalTareasColumna`,
  `FORM_SCRIPTS.js`) y agregar el mismo CSS de wrap/nunca-truncar + ancho estable entre reaperturas
  (`width`/`max-width: 15vw !important` en `thead th:nth-child(8)` y `tbody td:nth-child(8)`,
  `word-break: break-word` en `.celda-empresa-tarea`) en `CSS_AJUSTES_MISTAREAS` (170772588).
- [x] 3.2 Compilar con `compilar_y_previsualizar` y verificar, con una lectura fresca de
  `form.html`, que el wrap/ancho quedó aplicado solo a la columna Empresa (`nth-child(8)`), sin
  afectar Compromiso/Ver detalle ni `GRID_ARCHIVADOS`.

## 4. Avatar sin nombre + tooltip en Responsable y Desarrollador

- [x] 4.1 Editar `avatarConNombre` en `170421183-FORM_SCRIPTS.js` (evento `FORM_SCRIPTS` ya
  existente) para que devuelva solo el círculo de avatar (quitar el `<span class="text-truncate">`
  con el nombre y el wrapper `d-flex` que ya no hace falta) y agregar `title="<nombre>"` al círculo
  para el tooltip nativo del navegador. Aplica por igual a `RESPONSABLE` y `DESARROLLADOR` (ambos
  usan la misma función).
- [x] 4.2 Compilar con `compilar_y_previsualizar` y verificar, con una lectura fresca de
  `form.html`, que `avatarConNombre` sigue devolviendo `'-'` cuando no hay nombre (sin romper ese
  caso) y que el círculo con `title` quedó bien formado.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/misTareas.spec.js` con casos que abran `#modal-tareas-columna`
  sobre una tarea con `NOMBRE_ASIGNACION` largo y verifiquen que el texto se muestra completo (sin
  "…", sin scroll horizontal en la celda), permitiendo que la fila crezca; y un caso para nombre
  corto sin alteración visual.
- [x] 5.2 Agregar un caso que verifique, dentro de `GRID_TAREAS_COLUMNA`, que `dataTables_filter`
  aparece a la izquierda y `dataTables_length` a la derecha, y otro que confirme que
  `GRID_ARCHIVADOS` conserva su orden actual sin cambios.
- [x] 5.3 Agregar un caso de regresión que abra una columna, la cierre y la reabra, y verifique que
  el ancho de la columna "Nombre" (`thead th` correspondiente) no cambia entre aperturas.
- [x] 5.4 Agregar un caso para `EMPRESA`: tarea con `RAZON_SOCIAL` larga se muestra completa, sin
  truncar ni scroll horizontal (mismo criterio que 5.1 pero sobre `td:nth-child(8)`).
- [x] 5.5 Agregar un caso que verifique que `RESPONSABLE`/`DESARROLLADOR` muestran el avatar sin
  texto de nombre junto a él, y que el `title` del avatar contiene el nombre completo esperado
  (también se actualizó un test preexistente de este mismo bloque que todavía esperaba nombre en
  texto, de un change anterior).
- [x] 5.6 Correr, con el toolchain externo de `playwright/` (nunca `npm install` en el repo), los
  7 tests nuevos/tocados de este change (`npm test -- playwright/specs/misTareas.spec.js -g "..."`,
  acotado por nombre — a pedido explícito del desarrollador, no la suite completa) y confirmar que
  pasan antes de dar la task por terminada.

  3 fallas encontradas y corregidas en el camino (no se marcó la task hasta tenerlas en verde):
  1. El test preexistente "admin sin filtro de desarrollador..." (de un change ya archivado,
     `ba-mistareas-columnas-responsable-desarrollador-modal-estado`) y mi test nuevo de Empresa
     clickeaban `#CONTROL_FORM_17042400` ("Todo el equipo") sin abrir antes el popover de
     `#BTN_FILTROS` — bug preexistente no relacionado a este change (el toggle quedó detrás del
     popover desde `ba-mis-tareas-filtros-popover`, nunca actualizado en ese test). Se agregó el
     click a `#BTN_FILTROS` + `expect(#COLLAPSE_FILTROS).toBeVisible()` antes, mismo patrón que ya
     usa el resto del spec.
  2. Los helpers `filaConNombreQueNoEntraEnUnaLinea`/`filaConEmpresaQueNoEntraEnUnaLinea` dejaban el
     modal abierto cuando encontraban una fila que matcheaba en la primera columna revisada, y el
     test volvía a clickear `.btn-ver-columna` sobre un modal ya abierto (el backdrop interceptaba
     el click). Se corrigió cerrando el modal siempre antes de retornar (match o no).
  3. El test de orden de `GRID_ARCHIVADOS` comparaba la posición de `.dataTables_filter` vs
     `.dataTables_length`, pero `GRID_ARCHIVADOS` oculta su `.dataTables_filter` nativo por diseño
     (usa su propio input "Buscar" + "Ordenar por" fuera de DataTables) — no es una regresión de
     este change. Se reescribió el test para verificar directamente que el `order` CSS (el que
     aplica el reordenamiento, scoped a `#GRID_TAREAS_COLUMNA`) no llegó a los contenedores de
     `GRID_ARCHIVADOS`.

## 6. Verificación manual

- [x] 6.1 Abrir manualmente `#modal-tareas-columna` con una tarea de nombre largo, una corta, y una
  con razón social larga; confirmar visualmente el wrap por palabra sin truncar, que el ancho de
  columna se mantiene al reabrir, que Responsable/Desarrollador muestran solo avatar con tooltip al
  pasar el cursor, y que no se rompe el layout de ninguna otra columna (Prioridad, Avance y horas,
  Compromiso, Ver detalle); reportar el resultado al desarrollador con captura o, si no es posible,
  con descripción explícita de lo visto.

  Verificado en vivo con Claude in Chrome contra la instancia local (`USUARIOPRO`, admin, "Todo el
  equipo" activo): columna "Nombre" con nombres cortos y uno largo (ocupando varias líneas sin
  truncar), columna "Empresa" con una razón social larga ("RAMON OVIEDO EMPRENDIMIENTOS MERCANTILES
  S.A.", 3 líneas completas) y otra media ("Bonacorsi Servicios Sociales S.R.L", 2 líneas), columna
  "Desarrollador" visible junto con "Responsable" mostrando solo avatar (confirmado por JS que no
  hay `<span>` de nombre y que `title` tiene el nombre completo), sin romper Prioridad/Avance y
  horas/Compromiso/Ver detalle. **Confirmado explícitamente por el desarrollador** ("perfecto ahi lo
  vi y me gusto").
