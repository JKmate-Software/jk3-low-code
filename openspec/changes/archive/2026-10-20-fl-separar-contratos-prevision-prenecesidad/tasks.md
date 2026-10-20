## 1. Confirmación previa con el developer (bloqueante antes de implementar previsión)

- [x] 1.1 Confirmar qué significan "ver detalle" y "eliminar" para una fila de previsión
  (`CONFIG_CUOTAS_PERIODICAS`/`CONFIG_CUOTA_PER_CLIENTES`), o si el formulario nuevo es de solo
  lectura sin esas acciones (ver `design.md`, Open Questions). No bloquea el listado (tarea 2-3),
  solo las acciones de detalle/baja.
  **Resuelto:** "Ver detalle" muestra los artículos del servicio cubiertos por esa configuración de
  previsión (`SERVICIO_SEPELIO_ARTICULOS` filtrado por `COD_SERVICIO_SEPELIO`/`COD_CONFIGURACION`,
  vía procedure nuevo `PROC_LIST_ART_X_CONTR_PREV`, ver `design.md` Decisions/Context). "Eliminar" no
  se implementa.

## 2. Backend -- Contratos de previsión (procedure + menú)

- [x] 2.1 Escribir el script SQL del procedure nuevo `PROC_LIST_CONTR_PREV_X_SERV` (`SELECT
  DISTINCT` desde `SERVICIO_SEPELIO_ARTICULOS` -- join a `CONFIG_CUOTA_PER_CLIENTES` por
  `COD_CLIENTE_SS/COD_CONFIGURACION/ORDEN_SS` y a `CONFIG_CUOTAS_PERIODICAS` por
  `COD_CONFIGURACION`, filtrado por `SSA.COD_SERVICIO_SEPELIO` -- ver query verificada en
  `design.md`, Context) en
  `db-scripts/funeraria_contratos_prevision/aplicados/20261020-crear-proc-list-contr-prev-x-serv.sql`.
  Confirmado y aplicado por el developer; verificado con datos reales (`PROC_GET_MENU_LAT_FUN`
  aparte, ver 6.1).
- [x] 2.2 Escribir el script SQL que modifica `PROC_GET_MENU_LAT_FUN` para agregar el ítem
  "Contratos de Previsión" (`CODIGO='/abm/funeraria_contratos_prevision'`, condicionado a
  `TIPO_SERVICIO.CONTRATOS_PREV_UTILI = 1`, mismo patrón `HAB_*` que los ítems existentes) en
  `db-scripts/funeraria_contratos_prevision/aplicados/20261020-agregar-item-menu-contratos-prevision.sql`.
  Confirmado y aplicado; verificado llamando al procedure real (servicio 59132, devuelve el ítem
  nuevo con `ORDEN=27`).
- [x] 2.3 Escribir el script SQL del procedure nuevo `PROC_LIST_ART_X_CONTR_PREV`
  (`COD_SERVICIO_SEPELIO`, `COD_CONFIGURACION` -- artículos de `SERVICIO_SEPELIO_ARTICULOS` join
  `ARTICULOS`, ver query verificada en `design.md` Decisions/Context) en
  `db-scripts/funeraria_contratos_prevision/aplicados/20261020-crear-proc-list-art-x-contr-prev.sql`.
  Confirmado y aplicado por el developer.

## 3. Formulario nuevo `funeraria_contratos_prevision`

- [x] 3.1 Crear el formulario con `crear_formulario`, clonando la estructura visual de
  `100385092-funeraria_contratos` (grilla, botón "Ver detalle" -- sin "Eliminar").
  **Nota:** `crear_formulario`/`listar_categorias_proceso`/`listar_tablas_existentes` fallan en esta
  instancia (procedures internos `disCatProcesosJK3`/`disTablasSistemas` faltantes -- problema de
  entorno, no de negocio). El developer dio de alta el formulario manualmente en el IDE
  (`COD_PROCESO_SISTEMA=1125813955`, `PROCESO=abm/funeraria_contratos_prevision`); la estructura
  visual se clonó a mano con `crear_control`/`agregar_columna_grilla` (sí funcionan) en la task 3.2.
- [x] 3.2 Crear los controles con `crear_control` (grilla `GRIDPREVISION` análoga a
  `GRIDPRENECESIDAD` con columnas DESCRIPCION/FECHA_INICIO_F/IMPORTE/ESTADO_DEUDA/VENDEDOR/btnDet,
  controles ocultos equivalentes a `lblCodSerSep`/`lblCodigo`/`lblCodExt`, y el modal+grilla de
  detalle `MODARTPREV`/`DETARTPREV` -- columnas COD_ARTICULO/DESCRIPCION/CANTIDAD/MONTO -- análogos a
  `MODART`/`DETART` de `100385092-funeraria_contratos`).
- [x] 3.3 Dar de alta los webservices `PROC_LIST_CONTR_PREV_X_SERV` (listado) y
  `PROC_LIST_ART_X_CONTR_PREV` (detalle de artículos cubiertos) con
  `crear_webservice_desde_procedure` y linkearlos al formulario nuevo.
- [x] 3.4 Crear el evento `FORM_ONLOAD` (`crear_evento_formulario`, nombre de catálogo `onLoad`)
  replicando la obtención de sesión (`PCOD_SERVICIO_SEPELIO`, `CODIGO`, `PCOD_EXTINTO`) de
  `eventos/100385092-FORM_ONLOAD.js`.
- [x] 3.5 Crear el evento `FORM_SCRIPTS` (`crear_evento_formulario`, nombre de catálogo `SCRIPTS`)
  con `cargarData()` apuntando a `PROC_LIST_CONTR_PREV_X_SERV` y llenando `GRIDPREVISION`, con un
  link "Detalle" por fila (mismo patrón `btnDet`/`verDetCon` de
  `eventos/100385092-FORM_SCRIPTS.js`) que llama a `verDetContPrev(COD_CONFIGURACION)` -- ejecuta
  `PROC_LIST_ART_X_CONTR_PREV` con `COD_SERVICIO_SEPELIO` (de `lblCodSerSep`) y
  `COD_CONFIGURACION`, abre `MODARTPREV` y llena `DETARTPREV`. Sin acción "eliminar" (no aplica, ver
  `design.md` Decisions).
- [x] 3.6 Declarar las dependencias nuevas (`PROC_LIST_CONTR_PREV_X_SERV`,
  `PROC_LIST_ART_X_CONTR_PREV`) en `dependencias/dependencias.json` del formulario nuevo. Se
  reflejaron automáticamente al linkear los webservices en 3.3.
- [x] 3.7 Compilar y verificar (`compilar_y_previsualizar` + relectura en frío de
  `form.json`/`form.html`). `compiladoExitosamente: true`; `form.json`/`form.html` confirman
  `GRIDPREVISION` (6 columnas), `MODARTPREV`/`DETARTPREV` (4 columnas) y los eventos
  `FORM_onLoad`/`FORM_SCRIPTS` ya presentes.

## 4. Backend -- Botón de acceso en `consulta_serv_sepelio`

- [x] 4.1 Escribir el script SQL que modifica `PROC_GET_BOTONES_X_SSEP` para agregar la columna
  `HAB_CONTRATOS_PREVISION SMALLINT` (sourced de `TIPO_SERVICIO.CONTRATOS_PREV_UTILI`, mismo patrón
  que `HAB_CONTRATOS`/`PERMITE_MODIF_CONTRATOS`) en
  `db-scripts/consulta_serv_sepelio/aplicados/20261020-agregar-hab-contratos-prevision-botones-x-ssep.sql`.
  Confirmado y aplicado por el developer; verificado con datos reales (servicio 60644 →
  `HAB_CONTRATOS_PREVISION=1`, servicio 60647 → `0`).
- [x] 4.2 Agregar un `<div id="TAB_PREV">` análogo a `TAB_CON` en el HTMLBOX de `form.json`
  (`CONTROL_FORM_100381406`, formulario `1000110352-consulta_serv_sepelio`) con `modificar_control`.
- [x] 4.3 Modificar `eventos/1000110352-FORM_SCRIPTS.js`: agregar `$("#TAB_PREV").hide()` a
  `ocultarTodos()`, el show condicionado a `resultados[0].HAB_CONTRATOS_PREVISION === 1` dentro de
  `dibujarBotones()`, y el handler `$("#TAB_PREV").click(...)` que navegue a
  `/abm/funeraria_contratos_prevision` (mismo patrón que `$("#TAB_CON").click(...)`).
- [x] 4.4 Compilar y verificar (`compilar_y_previsualizar` + relectura en frío de
  `form.json`/`form.html`) que el botón aparece/desaparece según `CONTRATOS_PREV_UTILI` y navega
  correctamente. `compiladoExitosamente: true`; `form.html` confirma el `<div id="TAB_PREV">`
  renderizado; `PROC_GET_BOTONES_X_SSEP` real confirma `HAB_CONTRATOS_PREVISION` 1/0 según el
  servicio (60644/60647) -- el show/hide y la navegación en JS ya estaban verificados por lectura de
  `eventos/1000110352-FORM_SCRIPTS.js` (3.4). Sin correr Playwright en vivo (ver sección 5).

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear `playwright/specs/funerariaContratosPrevision.spec.js` con casos que carguen el
  formulario nuevo para un servicio con contratos de previsión, verifiquen el listado, y verifiquen
  que "Ver detalle" abre el modal con los artículos cubiertos de esa fila (sin acción "Eliminar", no
  se implementa).
  **No se pudo correr** (no existe `playwright/local/PLENITEST.json` ni el toolchain instalado en
  este checkout, ver `playwright/README.md`) -- selectores confirmados contra `form.json`/`form.html`
  reales, pendiente correr con el toolchain real antes de cerrar testing (ver `operationGuidance`).
- [x] 5.2 Agregar un caso en el spec de menú lateral de funeraria (o crear uno si no existe) que
  verifique la aparición/ausencia del ítem "Contratos de Previsión" según
  `TIPO_SERVICIO.CONTRATOS_PREV_UTILI`. Creado `playwright/specs/funerariaMenuLateral.spec.js`
  (no existía un spec de menú lateral). **No se pudo encontrar el JS que renderiza el menú** (no está
  en los eventos ni en `form.html` de los formularios explorados -- el developer confirmó que se
  arma dentro de cada formulario de funeraria vía plantilla/layout compartido al abrirlo desde
  `consulta_serv_sepelio`); el spec usa un locator por texto en vez de un selector de contenedor
  puntual. **No se pudo correr** (mismo motivo que 5.1) -- confirmar/ajustar con el toolchain real.
- [x] 5.3 Agregar un caso en el spec de `consulta_serv_sepelio` (o crear uno si no existe) que
  verifique la aparición/ausencia del botón de contratos de previsión según
  `TIPO_SERVICIO.CONTRATOS_PREV_UTILI`, y que el click navegue a `/abm/funeraria_contratos_prevision`.
  Agregado a `playwright/specs/consulta_serv_sepelio.spec.js` (ya existía). **No se pudo correr**
  (mismo motivo que 5.1); además depende de que la task 4.1 (`HAB_CONTRATOS_PREVISION`) ya esté
  aplicada en la base para pasar en runtime.

## 6. Testing con Claude in Chrome (complementario)

- [x] 6.1 Antes de implementar 2.1/3.x, explorar interactivamente contra la instancia local un
  servicio real con contratos de previsión conocidos y ejecutar el `SELECT` de
  `PROC_LIST_CONTR_PREV_X_SERV` a mano para confirmar que devuelve las filas esperadas.
  Verificado con `COD_SERVICIO_SEPELIO=60644`/`COD_CONFIGURACION=634671`: devuelve 1 fila de
  previsión ("SOL NUEVA POR WEB") y 29 artículos cubiertos vía el SELECT de `PROC_LIST_ART_X_CONTR_PREV`.

## 7. Verificación manual

- [x] 7.1 Validar visualmente (captura) que el ítem "Contratos de Previsión" se ve y ordena
  correctamente en el menú lateral junto al resto de los ítems del servicio, y que el botón
  equivalente en `consulta_serv_sepelio` aparece correctamente en su panel de acciones.
  Confirmado explícitamente por el developer: validó manualmente contra la instancia real y está
  bien.
