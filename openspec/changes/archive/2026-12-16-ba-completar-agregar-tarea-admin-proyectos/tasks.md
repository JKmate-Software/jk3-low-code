## 1. Columnas MODULO y SPRINT a SELECTDATASET

- [x] 1.1 `modificar_columna_grilla` sobre `CONTROL_GRID_100201966_1` (MODULO): `COD_TIPO_CONTROL` 6
  → 17, `DATASET = "SELECT M.NOMBRE_MODULO, M.COD_MODULO FROM MODULOS_MODELOS M ORDER BY M.NOMBRE_MODULO"`,
  `CAMPO_CLAVE_DATASET = COD_MODULO`, `CAMPO_DESC_DATASET = NOMBRE_MODULO`, `CAMPO_FILTRO = "A"`.
  Verificar con `compilar_y_previsualizar` + lectura fresca de `form.json`/`form.html` que la
  columna renderiza como select.
- [x] 1.2 `modificar_columna_grilla` sobre `CONTROL_GRID_100201966_10` (SPRINT): `COD_TIPO_CONTROL`
  6 → 17, `DATASET = "SELECT P.DESCRIPCION, P.COD_SPRINT FROM PROYECTOS_SPRINTS P ORDER BY P.DESCRIPCION"`,
  `CAMPO_CLAVE_DATASET = COD_SPRINT`, `CAMPO_DESC_DATASET = DESCRIPCION`, `CAMPO_FILTRO = "A"`.
  Verificar con `compilar_y_previsualizar` + lectura fresca de `form.json`/`form.html`.

## 2. FECHA_INICIO y FECHA_FIN a INPUT DATE2

- [x] 2.1 `modificar_columna_grilla` sobre `CONTROL_GRID_100201966_14` (FECHA_INICIO) y
  `CONTROL_GRID_100201966_15` (FECHA_FIN): `COD_TIPO_CONTROL` 18 → 27. `compilar_y_previsualizar` +
  lectura fresca de `form.json`/`form.html` confirmando el cambio de tipo en ambas columnas.
  **Revertido tras 2.2** (ver `design.md` - Risks): el tipo 27 no genera template distinto para
  columnas de grilla (compilador usa el mismo `MACRO:"DATE"` que tipo 18) — no tenía efecto real, se
  volvió a `COD_TIPO_CONTROL` 18 (confirmado con `compilar_y_previsualizar` + lectura fresca).
- [x] 2.2 Verificación manual: agregar una tarea-actividad desde el ícono "+" y confirmar en la
  consola del navegador que ya no aparece el warning `Requested unknown parameter
  'COL_100201966_14'` (ni el equivalente de FECHA_FIN). Si persiste, investigar cómo
  `FuncionesGrillas.agregarFilaInline`/DataTables arma el `data` de esa celda antes de intentar otro
  ajuste (ver `design.md` - Risks). Requiere confirmación del desarrollador (captura de consola o
  descripción explícita de lo visto).
  **Confirmado por el desarrollador** (captura): el editor inline de la celda Fecha Fin muestra
  literalmente `&comilla;&comilla;` en vez de un input de fecha funcional — confirma que el problema
  es el template `MACRO:"DATE"` del framework (bug preexistente, no relacionado al tipo de control),
  no resuelto por el cambio de tipo. Se decidió con el desarrollador revertir a tipo 18 y dejar el
  bug de templating documentado como fuera de alcance de este change.

## 3. Completar el objeto `row` de `agregarFilaGrilla`

- [x] 3.1 Editar `eventos/1002011598-FORM_SCRIPTS.js`, función `agregarFilaGrilla(id)`: agregar
  `row.COD_SPRINT = ";"` y ajustar `row.ENTORNO`/el resto de campos que correspondan al nuevo
  formato `"codigo;descripcion"` de las columnas convertidas en la sección 1, reescribiendo el
  archivo completo y releyéndolo en frío para confirmar que no se perdió código.
  **Nota de implementación:** el campo real que enlaza la columna SPRINT con la fila es `SPRINT`
  (`CAMPO` de `CONTROL_GRID_100201966_10` en `form.json`), no `COD_SPRINT` — se usó `row.SPRINT = ";"`.
  `row.MODULO` apuntaba a `resultados.NOMBRE_MODULO`, un campo que `BrowserDependencias`
  (`PROC_GET_TAREAS_ACTIV_DEPEND`) nunca devuelve (solo expone `COD_TAREA`/`TAREA`/`COD_ACTIVIDAD`/
  `NOMBRE_ACTIVIDAD`); se dejó `row.MODULO = ";"` siguiendo el mismo patrón ya usado para
  `COD_AREA_PROYECTO`/`COD_PROCESO_PROYECTO` (selector vacío, editable luego).
- [x] 3.2 Verificación manual: agregar una tarea-actividad nueva y confirmar que las celdas MODULO,
  SPRINT y ENTORNO de esa fila abren su selector y permiten elegir un valor (no quedan vacías ni de
  solo lectura). Requiere confirmación del desarrollador.
  **Confirmado por el desarrollador.**

## 4. Una sola función de alta vigente

- [x] 4.1 Confirmar en el formulario compilado (`form.html`) o junto al desarrollador si existe una
  propiedad de `GRILLA_TAREAS` (`COD_PROCESO_SISTEMA_CONTROL` 100201966) para ocultar el botón
  nativo de alta del framework; si no existe, ocultarlo vía CSS/JS acotado al ID `GRILLA_TAREAS` en
  `eventos/1002011598-FORM_SCRIPTS.js` (comentario con fecha y autor si se comenta/reemplaza código
  existente).
  **Confirmado en `form.html`:** no hay ninguna propiedad de `GRILLA_TAREAS` en `form.json` que
  controle el botón nativo — el framework lo renderiza siempre dentro de un
  `<div class="row" style="display:none">` fijo (ya oculto por defecto en el HTML compilado, sin
  ninguna propiedad declarada que lo controle). Se agregó igualmente un `<style>` inyectado por JS
  en `FORM_SCRIPTS.js`, acotado por el `onclick` exacto de ese botón
  (`FuncionesGrillas.agregarFilaGrilla('GRILLA_TAREAS','100201966')`) con `!important`, como
  resguardo ante que el framework lo muestre dinámicamente (no se encontró en este formulario qué
  JS del framework decide mostrar/ocultar ese contenedor).
- [x] 4.2 Verificación manual: confirmar que en `GRILLA_TAREAS` solo queda visible un control para
  agregar fila (el ícono "+" vía `agregarFilaGrilla`/`BrowserDependencias`), y que ya no está
  disponible el alta nativa del framework sin pasar por el browser. Requiere confirmación del
  desarrollador (captura o descripción explícita).
  **Confirmado por el desarrollador.**

## 5. Cierre

- [x] 5.1 `compilar_y_previsualizar` final sobre todo el lote de cambios de estructura y lectura
  fresca de `form.json`/`form.html` confirmando los 4 controles de grilla modificados
  (`CONTROL_GRID_100201966_1`, `_10`, `_14`, `_15`) y el evento `FORM_SCRIPTS.js` actualizado.
  **Estado final tras 2.2**: `_1` (MODULO) y `_10` (SPRINT) quedan en `COD_TIPO_CONTROL` 17;
  `_14`/`_15` (FECHA_INICIO/FIN) quedan en 18 (revertidos, ver sección 2). Recompilado y verificado
  con lectura fresca de `form.json`.
- [x] 5.2 Verificación manual integral contra los criterios de aceptación de la tarea JKmate #7175:
  alta de fila sin warnings, MODULO/SPRINT/ENTORNO editables como select, y una sola función de alta
  vigente. Requiere confirmación del desarrollador.
  **Confirmado por el desarrollador**, con la salvedad ya documentada en la sección 2: el warning de
  DataTables es un bug preexistente del framework (`MACRO:"DATE"`), fuera de alcance de este change
  (ver `design.md` - Risks).

## 6. Testing automatizado (Playwright)

- [ ] 6.1 `administrador_proyectos` (`1002011598`) ya está en `playwright/formularios.json`: lo
  cubre el spec genérico de smoke `playwright/specs/_smoke.spec.js` (abre el formulario y
  responde), sin necesitar un spec propio. Correr `npm test -- -g "administrador_proyectos"` y
  confirmar que pasa. Recordar: un verde de este smoke no valida el flujo de negocio de agregar
  tarea — eso lo cubren las verificaciones manuales de las secciones 2, 3 y 4.
  **Bloqueado por un problema de entorno ajeno a este change**: `npm test -- -g
  "administrador_proyectos" --project=CREAR` aborta la fase de carga de specs con `TypeError:
  loadConfig is not a function` — 25 archivos de `playwright/specs/` todavía importan `loadConfig`
  de `helpers/login.js`, función que el commit `f35422c` ("Rediseño de testing con playwright")
  reemplazó por `entornoActivo()` sin migrar todos los specs consumidores (un precedente ya
  documentado: `visualizacion_datos_contratos_ss2.spec.js` fue deshabilitado el 2026-10-06 por el
  mismo motivo, con nota "ANULADO ... para reactivarlo: migrar a entornoActivo()"). Playwright carga
  todos los specs para descubrir tests aunque se filtre con `-g`, así que esto bloquea la suite
  completa, no solo `administrador_proyectos`. Decisión con el desarrollador: se deja fuera de este
  change (no se migran/tocan los 25 specs acá) y se reporta como tarea propia de testing-infra. Esta
  task queda sin poder verificarse hasta que ese bloqueo se resuelva en esa tarea aparte.
  Reportado como tarea JKmate #7281 ("Migrar specs de Playwright de loadConfig() a
  entornoActivo() (25 specs rotos)").
