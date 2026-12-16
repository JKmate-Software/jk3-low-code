## 1. Columnas MODULO y SPRINT a SELECTDATASET

- [ ] 1.1 `modificar_columna_grilla` sobre `CONTROL_GRID_100201966_1` (MODULO): `COD_TIPO_CONTROL` 6
  → 17, `DATASET = "SELECT M.NOMBRE_MODULO, M.COD_MODULO FROM MODULOS_MODELOS M ORDER BY M.NOMBRE_MODULO"`,
  `CAMPO_CLAVE_DATASET = COD_MODULO`, `CAMPO_DESC_DATASET = NOMBRE_MODULO`, `CAMPO_FILTRO = "A"`.
  Verificar con `compilar_y_previsualizar` + lectura fresca de `form.json`/`form.html` que la
  columna renderiza como select.
- [ ] 1.2 `modificar_columna_grilla` sobre `CONTROL_GRID_100201966_10` (SPRINT): `COD_TIPO_CONTROL`
  6 → 17, `DATASET = "SELECT P.DESCRIPCION, P.COD_SPRINT FROM PROYECTOS_SPRINTS P ORDER BY P.DESCRIPCION"`,
  `CAMPO_CLAVE_DATASET = COD_SPRINT`, `CAMPO_DESC_DATASET = DESCRIPCION`, `CAMPO_FILTRO = "A"`.
  Verificar con `compilar_y_previsualizar` + lectura fresca de `form.json`/`form.html`.

## 2. FECHA_INICIO y FECHA_FIN a INPUT DATE2

- [ ] 2.1 `modificar_columna_grilla` sobre `CONTROL_GRID_100201966_14` (FECHA_INICIO) y
  `CONTROL_GRID_100201966_15` (FECHA_FIN): `COD_TIPO_CONTROL` 18 → 27. `compilar_y_previsualizar` +
  lectura fresca de `form.json`/`form.html` confirmando el cambio de tipo en ambas columnas.
- [ ] 2.2 Verificación manual: agregar una tarea-actividad desde el ícono "+" y confirmar en la
  consola del navegador que ya no aparece el warning `Requested unknown parameter
  'COL_100201966_14'` (ni el equivalente de FECHA_FIN). Si persiste, investigar cómo
  `FuncionesGrillas.agregarFilaInline`/DataTables arma el `data` de esa celda antes de intentar otro
  ajuste (ver `design.md` - Risks). Requiere confirmación del desarrollador (captura de consola o
  descripción explícita de lo visto).

## 3. Completar el objeto `row` de `agregarFilaGrilla`

- [ ] 3.1 Editar `eventos/1002011598-FORM_SCRIPTS.js`, función `agregarFilaGrilla(id)`: agregar
  `row.COD_SPRINT = ";"` y ajustar `row.ENTORNO`/el resto de campos que correspondan al nuevo
  formato `"codigo;descripcion"` de las columnas convertidas en la sección 1, reescribiendo el
  archivo completo y releyéndolo en frío para confirmar que no se perdió código.
- [ ] 3.2 Verificación manual: agregar una tarea-actividad nueva y confirmar que las celdas MODULO,
  SPRINT y ENTORNO de esa fila abren su selector y permiten elegir un valor (no quedan vacías ni de
  solo lectura). Requiere confirmación del desarrollador.

## 4. Una sola función de alta vigente

- [ ] 4.1 Confirmar en el formulario compilado (`form.html`) o junto al desarrollador si existe una
  propiedad de `GRILLA_TAREAS` (`COD_PROCESO_SISTEMA_CONTROL` 100201966) para ocultar el botón
  nativo de alta del framework; si no existe, ocultarlo vía CSS/JS acotado al ID `GRILLA_TAREAS` en
  `eventos/1002011598-FORM_SCRIPTS.js` (comentario con fecha y autor si se comenta/reemplaza código
  existente).
- [ ] 4.2 Verificación manual: confirmar que en `GRILLA_TAREAS` solo queda visible un control para
  agregar fila (el ícono "+" vía `agregarFilaGrilla`/`BrowserDependencias`), y que ya no está
  disponible el alta nativa del framework sin pasar por el browser. Requiere confirmación del
  desarrollador (captura o descripción explícita).

## 5. Cierre

- [ ] 5.1 `compilar_y_previsualizar` final sobre todo el lote de cambios de estructura y lectura
  fresca de `form.json`/`form.html` confirmando los 4 controles de grilla modificados
  (`CONTROL_GRID_100201966_1`, `_10`, `_14`, `_15`) y el evento `FORM_SCRIPTS.js` actualizado.
- [ ] 5.2 Verificación manual integral contra los criterios de aceptación de la tarea JKmate #7175:
  alta de fila sin warnings, MODULO/SPRINT/ENTORNO editables como select, y una sola función de alta
  vigente. Requiere confirmación del desarrollador.

## 6. Testing automatizado (Playwright)

- [ ] 6.1 `administrador_proyectos` (`1002011598`) ya está en `playwright/formularios.json`: lo
  cubre el spec genérico de smoke `playwright/specs/_smoke.spec.js` (abre el formulario y
  responde), sin necesitar un spec propio. Correr `npm test -- -g "administrador_proyectos"` y
  confirmar que pasa. Recordar: un verde de este smoke no valida el flujo de negocio de agregar
  tarea — eso lo cubren las verificaciones manuales de las secciones 2, 3 y 4.
