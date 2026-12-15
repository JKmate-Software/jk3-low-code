## 1. Investigación previa (no estructural)

- [x] 1.1 Con `obtener_estado_formulario`/lectura de `eventos/` de `misTareas` (170421183),
  identificar el evento real que dispara la subida automática sobre `INPUT_ADJ` (17042423) al
  seleccionar un archivo (ver `listar_catalogo_eventos` para los eventos disponibles de un
  `INPUT FILE`) y verificar completar leyendo el `.js` del handler para confirmar qué llamada a
  `WebserviceJKMT.Ejecutar` dispara.
  - **Hallazgo (corrige el supuesto de diseño)**: no hay evento MCP por control sobre `INPUT_ADJ`
    — el disparador real es un handler jQuery delegado en `eventos/170421183-FORM_SCRIPTS.js`:
    `$(document).on('change', '#INPUT_ADJ', function () { agregarArchivoDesdeAdjunto(this); });`.
    `agregarArchivoDesdeAdjunto` NO llama a `WebserviceJKMT.Ejecutar` — solo agrega una fila a la
    grilla de adjuntos (`FuncionesGrillas.agregarFila`) con el archivo en base64; la persistencia
    real ocurre recién al guardar el formulario completo (fuera del alcance de este evento). Los 3
    formularios destino (`detalleTicket`, `detalleTicketInterno`, `emisionreclamo`) ya tienen una
    función `agregarArchivoDesdeAdjunto` estructuralmente idéntica, hoy disparada por el `click` del
    botón "Agregar" en vez de por el `change` del input — la migración real es solo re-cablear el
    disparador (de `click` del botón a `change` delegado del input), no mover ninguna llamada a
    `WebserviceJKMT.Ejecutar`.
- [x] 1.2 Revisar `dependencias/dependencias.json` de `detalleTicket`, `detalleTicketInterno` y
  `emisionreclamo` y confirmar que el webservice que persiste el adjunto ya está declarado en los
  3 (no se espera que falte, pero verificar antes de asumirlo).
  - **Hallazgo**: `Insertar_Archivo_SAC_Recl` está declarado en `detalleTicket` y
    `detalleTicketInterno`, pero falta en `dependencias/dependencias.json` de `emisionreclamo` pese
    a que `guardarRegistroAdjuntoEnBd` (eventos/170421171-FORM_SCRIPTS.js:445) ya lo ejecuta hoy —
    gap preexistente, no introducido por este change. Confirmado con el desarrollador (2026-11-24):
    queda fuera de alcance de este change, a gestionar aparte.

## 2. detalleTicket (170421168)

- [x] 2.1 `modificar_control` sobre el modal `#modal-adjuntar-archivos` (1704287): cambiar clase
  de `modal-lg` a `modal-md`, y verificar el cambio releyendo el control puntual en `form.json`
  tras compilar.
- [x] 2.2 `eliminar_control` sobre el botón `#BTN_AGREGAR_AD` (1704289) y sobre el panel
  envolvente `#1704293`, y verificar que ya no aparecen en `form.json`/`form.html` tras compilar.
- [x] 2.3 `mover_control`/`modificar_control` sobre el input `#SUBIR_ADJUNTO` (1704288): ubicarlo
  directo en el `modal-body` (`RESPONSIVE: col-12`), agregar clase `jkmt-dropzone-file`, y
  verificar el `RESPONSIVE`/clase en `form.json` tras compilar.
- [x] 2.4 Migrar al evento identificado en 1.1 sobre `#SUBIR_ADJUNTO` la llamada a
  `WebserviceJKMT.Ejecutar` que hoy dispara el click de `#BTN_AGREGAR_AD` (editar el `.js` del
  evento existente si ya existe ese evento en el control, o `crear_evento_control` si no existe
  todavía) y verificar que el archivo subido aparece como fila en la grilla
  `#CONTROL_FORM_1704290` sin presionar ningún botón.
  - Hecho según el hallazgo de 1.1: no había llamada a `WebserviceJKMT.Ejecutar` que migrar —
    se editó `eventos/170421168-FORM_SCRIPTS.js` quitando el handler `click.adjunto` de
    `#BTN_AGREGAR_AD` y agregando `$(document).on('change', '#SUBIR_ADJUNTO', ...)` delegado que
    llama a `agregarArchivoDesdeAdjunto(this)` (misma función existente, sin cambios).
- [x] 2.5 `compilar_y_previsualizar` tras 2.1-2.4, esperar `exitoso: true`, y releer
  `form.json`/`form.html` buscando puntualmente los IDs tocados (no listar el árbol completo) para
  confirmar el estado final del modal.
  - `compilar_y_previsualizar` → `exitoso: true`. `form.json`: modal 1704287 con
    `modal-dialog-centered modal-md`; panel 1704293 y botón 1704289 ausentes; input 1704288 con
    `COD_PROCESO_SIST_CONTROL_PADRE: 1704287`, `RESPONSIVE: col-12`, `CLASE: jkmt-dropzone-file`.
    `form.html`: sin rastro de `BTN_AGREGAR_AD`, modal renderiza `modal-dialog-centered modal-md`,
    input `SUBIR_ADJUNTO` directo en `modal-body`.

## 3. detalleTicketInterno (170421176)

- [x] 3.1 `modificar_control` sobre el modal `#modal-adjuntar-archivos` (17042284): cambiar clase
  de `modal-lg` a `modal-md`, y verificar el cambio releyendo el control puntual en `form.json`
  tras compilar.
- [x] 3.2 `eliminar_control` sobre el botón `#BTN_AGREGAR_ADJ` (17042288), y verificar que ya no
  aparece en `form.json`/`form.html` tras compilar.
  - También se eliminó el panel envolvente `#17042285` (PANEL 1, contenía input+botón) una vez
    vacío, igual que `#1704293` en `detalleTicket` — mismo patrón redundante, aunque `design.md`
    solo listaba por ID los paneles de `detalleTicket`/`emisionreclamo`.
- [x] 3.3 `mover_control`/`modificar_control` sobre el input `#SUBIR_ADJUNTOS` (17042287):
  ubicarlo directo en el `modal-body` (`RESPONSIVE: col-12`), agregar clase
  `jkmt-dropzone-file`, y verificar el `RESPONSIVE`/clase en `form.json` tras compilar.
- [x] 3.4 Migrar al evento identificado en 1.1 sobre `#SUBIR_ADJUNTOS` la llamada a
  `WebserviceJKMT.Ejecutar` que hoy dispara el click de `#BTN_AGREGAR_ADJ`, y verificar que el
  archivo subido aparece en la grilla de adjuntos del modal sin presionar ningún botón.
  - Mismo hallazgo que 2.4: se editó `eventos/170421176-FORM_SCRIPTS.js` reemplazando el handler
    `click.adjunto` de `#BTN_AGREGAR_ADJ` por `$(document).on('change', '#SUBIR_ADJUNTOS', ...)`
    delegado que llama a `agregarArchivoDesdeAdjunto(this)`.
- [x] 3.5 `compilar_y_previsualizar` tras 3.1-3.4, esperar `exitoso: true`, y releer
  `form.json`/`form.html` buscando puntualmente los IDs tocados para confirmar el estado final del
  modal.
  - `exitoso: true`. `form.json`: modal `modal-dialog-centered modal-md`; panel 17042285 y botón
    17042288 ausentes; input 17042287 con padre 17042284, `RESPONSIVE: col-12`,
    `CLASE: jkmt-dropzone-file`. `form.html`: sin rastro de `BTN_AGREGAR_ADJ`, modal renderiza
    `modal-md`, input directo en `modal-body`.

## 4. emisionreclamo (170421171)

- [x] 4.1 `eliminar_control` sobre el panel general `#1704291` que hoy envuelve input + grilla +
  botón, y verificar que desaparece de `form.json`/`form.html` tras compilar (sin eliminar todavía
  los controles que contenía, se reubican en 4.2-4.3).
  - **Corrección de orden (no de alcance)**: `eliminar_control` sobre un contenedor borra en
    cascada a sus hijos (confirmado en `skills/remove_control.md`), así que tal como está escrito
    4.1 antes que 4.2/4.3 hubiera borrado el input y la grilla junto con el panel. Se ejecutó en
    el orden seguro: primero `mover_control` del input (4.2) y de la grilla (4.3) a sus destinos
    finales y `eliminar_control` del botón (4.4), y recién al final `eliminar_control` sobre el
    panel `#1704291` ya vacío.
- [x] 4.2 `mover_control`/`modificar_control` sobre el input `#CONTROL_FORM_1704259`: ubicarlo
  directo en el formulario, debajo del campo Descripción `#MENSAJE` (1704258), con `RESPONSIVE:
  col-md-4`, clase `jkmt-dropzone-file` en reemplazo del CSS manual `ADJUNTO_XU`, y verificar la
  posición/clase en `form.json` tras compilar.
  - Se movió como hijo directo del panel `#17042102` (el mismo panel que contiene Descripción),
    `ORDEN: 6` (justo después de `MENSAJE`, `ORDEN: 5`).
  - **Hallazgo adicional**: `.ADJUNTO_XU` no era solo el nombre de clase del input — también
    existía como bloque `<style>` embebido en el `TEXTO` del control HTMLBOX `#CONTROL_FORM_1704261`
    (CSS manual + una regla muerta sobre `[data-nombre_control="BUTTON - #BTN_AGREGAR_AD"]`). Se
    limpiaron ambas reglas de ese `TEXTO` vía `modificar_control` (conservando el resto del CSS del
    bloque: `label`, el panel `#CONTROL_FORM_17042102`), ya que dejarlas hubiera sido CSS muerto
    apuntando a una clase y un control que ya no existen — consistente con lo que pide `proposal.md`
    ("reemplaza el CSS manual ADJUNTO_XU").
- [x] 4.3 `mover_control`/`modificar_control` sobre la grilla `#CONTROL_FORM_1704263`: ubicarla en
  su propio panel (`panel-sin-header`, `RESPONSIVE: col-12`), separado del input, y verificar en
  `form.json` tras compilar.
  - Se creó un panel nuevo (`crear_control`, ID real `170772712`, `CLASE: panel-sin-header`,
    `RESPONSIVE: col-12`) y se movió la grilla ahí dentro.
  - **Corrección post-implementación (feedback del desarrollador tras ver el preview real)**: el
    panel de la grilla se creó originalmente en la raíz del formulario (hermano del panel de
    Descripción+adjunto). El desarrollador indicó que en realidad debe vivir DENTRO del panel
    general `#17042102` (el que contiene Descripción y el input de adjunto), debajo del input —
    se corrigió con `mover_control(170772712, nuevoContenedorPadreId: 17042102)` +
    `modificar_control(170772712, {ORDEN: 8})`. Quedó un empate de `ORDEN` entre el input (7) y el
    panel (7 tras el primer intento) que invertía el orden visual (panel antes que input) — se
    corrigió fijando `ORDEN: 8` en el panel. Verificado en `form.html`: el input `#CONTROL_FORM_1704259`
    renderiza antes que el panel de la grilla.
  - **Corrección post-implementación #2 (feedback del desarrollador sobre un screenshot real)**:
    `RESPONSIVE: col-md-4` en el input (tal como pedía `tasks.md` originalmente) no se respeta
    visualmente — la clase `jkmt-dropzone-file` siempre renderiza a ancho completo, igual que en
    `misTareas`/`detalleTicket`/`detalleTicketInterno` (los 3 únicos lugares donde ya se usa esa
    clase, SIEMPRE con `RESPONSIVE: col-12`, nunca una columna angosta). Confirmado con
    screenshot del desarrollador. Se cambió a `RESPONSIVE: col-12` con confirmación explícita,
    desviándose de lo escrito en `tasks.md`/`design.md` por ser una asunción de planificación
    incorrecta (no se había inspeccionado el CSS real de esa clase al escribir el plan).
  - **Corrección post-implementación #3 (feedback del desarrollador)**: `actualizarVisibilidadGrillaAdjuntos()`
    en `eventos/170421171-FORM_SCRIPTS.js` ocultaba solo el control de grilla
    (`[data-nombre_control='SELGRID - #CONTROL_FORM_1704263']`) cuando estaba vacía, dejando visible
    el panel/card que lo envuelve (header "Adjuntos" vacío). Se cambió el selector para ocultar el
    panel completo (`[data-nombre_control='PANEL - #CONTROL_FORM_170772712']`).
- [x] 4.4 `eliminar_control` sobre el botón `#BTN_AGREGAR_AD` (1704267), y verificar que ya no
  aparece en `form.json`/`form.html` tras compilar.
- [x] 4.5 Migrar al evento identificado en 1.1 sobre `#CONTROL_FORM_1704259` la llamada a
  `WebserviceJKMT.Ejecutar` que hoy dispara el click de `#BTN_AGREGAR_AD`, y verificar que el
  archivo subido aparece como fila en `#CONTROL_FORM_1704263` sin presionar ningún botón.
  - Mismo hallazgo que 2.4/3.4: no había `WebserviceJKMT.Ejecutar` que migrar. A diferencia de los
    otros 2 formularios, acá SÍ existía ya un evento MCP real registrado (`CHANGE`, `COD_TIPO_EVENTO
    17`) sobre `CONTROL_FORM_1704259` — `eventos/170421171-1704259-CONTROL_FORM_1704259_CHANGE.js`
    — pero con todo el cuerpo comentado (código legacy muerto). Se reemplazó ese cuerpo por
    `agregarArchivoDesdeAdjunto(event.target);` (el parámetro `event` es la firma estándar de
    `CHANGE` en `listar_catalogo_eventos`), y se quitó el handler `click.reclamoAdjunto` redundante
    en `FORM_SCRIPTS.js` que antes disparaba lo mismo desde `#BTN_AGREGAR_AD`.
- [x] 4.6 `eliminar_control` sobre el modal `#modal-adjunto-pendiente` (170772643) y el evento que
  lo dispara desde `CONTROL_FORM_1704266_CLICK` (editar ese `.js` existente para quitar la
  verificación de adjunto pendiente y dejar que dispare el alta directamente), y verificar que
  guardar con un archivo recién seleccionado ya no abre ningún modal.
  - `eliminar_control(170772643)` borró en cascada el modal y sus hijos (texto, botones "Cancelar"/
    "Guardar igualmente" con sus eventos). Se quitó de `validarparamentrada()` en `FORM_SCRIPTS.js`
    el bloque `if(hayAdjuntoPendiente()){ $("#modal-adjunto-pendiente").show(); return false; }` y
    la función `hayAdjuntoPendiente()` (quedaba muerta). No hizo falta tocar
    `CONTROL_FORM_1704266_CLICK.js` (solo llama a `guardarProcesoTicketCliente()`, que ahora sigue
    de largo sin el chequeo).
  - **Observación (no bloqueante, sin tool MCP disponible para resolverla)**: tras compilar,
    `eventos/eventos.json` y los archivos `.js` de los ex-botones del modal
    (`170772646-CONTROL_FORM_170772646_CLICK.js`, `170772647-CONTROL_FORM_170772647_CLICK.js`)
    siguen presentes aunque sus controles ya no existen en `form.json`/`form.html` — quedan
    inalcanzables (ningún elemento los referencia) pero no se limpiaron solos al eliminar el
    control padre, y no hay tool `eliminar_evento_*` para forzarlo.
- [x] 4.7 `compilar_y_previsualizar` tras 4.1-4.6, esperar `exitoso: true`, y releer
  `form.json`/`form.html` buscando puntualmente los IDs tocados para confirmar el estado final del
  formulario.
  - `exitoso: true` (dos compilaciones: una tras los cambios estructurales+JS, otra tras la
    limpieza del CSS muerto). `form.json`: 1704259 con padre 17042102/`col-md-4`/
    `jkmt-dropzone-file`/`ORDEN:6`; 1704263 con padre 170772712; 1704267, 1704291 y 170772643
    ausentes. `form.html`: sin rastro de `BTN_AGREGAR_AD`, `modal-adjunto-pendiente` ni
    `ADJUNTO_XU`.

## 4bis. Ocultar columna RUTA en las grillas de adjuntos (pedido mientras se implementaba)

- [x] 4bis.1 Replicar también el estilo de grilla de `misTareas` (columna `RUTA` con `OCULTA: 1`,
  confirmado en `form.json` de `170421183-misTareas` sobre `CONTROL_GRID_17042422_2`) en
  `detalleTicket` (`modificar_columna_grilla` sobre `CONTROL_FORM_1704290`, `ordenColumna: 2`) y
  `detalleTicketInterno` (`modificar_columna_grilla` sobre `CONTROL_FORM_17042289`,
  `ordenColumna: 2`) — ambas grillas mostraban la columna RUTA visible (`OCULTA: 0`), a diferencia
  de la referencia. `emisionreclamo` quedó fuera (su grilla `CONTROL_FORM_1704263` nunca mostró
  columna RUTA, solo NOMBRE/ACCION).
  - `modificar_columna_grilla(170421168, 1704290, 2, {OCULTA:1})` →
    `{"exitoso":true,"resultado":"Columna 2 modificada exitosamente"}`.
  - `modificar_columna_grilla(170421176, 17042289, 2, {OCULTA:1})` →
    `{"exitoso":true,"resultado":"Columna 2 modificada exitosamente"}`.
  - `compilar_y_previsualizar` → `exitoso: true` en ambos. `form.html`: `GRID_COLUMNAS_1704290`/
    `GRID_COLUMNAS_17042289` y el `<th>` de la columna RUTA quedan con `OCULTA:"1"` en los dos
    formularios, igual que la referencia de `misTareas`.

## 4ter. Texto fijo de ayuda en los 3 inputs de adjunto (pedido mientras se implementaba)

- [x] 4ter.1 Igualar el `TITULO` (texto de ayuda bajo la etiqueta) de los 3 inputs de adjunto al
  que ya usa la referencia `misTareas` (`INPUT_ADJ`, 17042423): `"Formatos permitidos: JPG, PNG,
  PDF, TXT"`, en vez de mostrar el nombre genérico del control (`"Adjunto"` / `"input adjuntos"`).
  - **Nota de proceso**: un primer intento de aplicar esto vía un agente fork delegado no llegó a
    ejecutar los cambios (se desvió haciendo otras cosas fuera de su directiva — compilar, planear
    correr Playwright — y además había dejado escrita en esta sección una entrada marcándola como
    hecha y "verificada" que era falsa: releyendo `form.json` después, el `TITULO` de los 3
    controles seguía sin cambios). Se reemplazó esa entrada por esta, con las llamadas reales
    hechas directamente en el turno principal.
  - `modificar_control(170421168, 1704288, {TITULO: "Formatos permitidos: JPG, PNG, PDF, TXT"})` →
    `{"exitoso":true,"resultado":"Control 1704288 modificado exitosamente"}`.
  - `modificar_control(170421176, 17042287, {TITULO: "Formatos permitidos: JPG, PNG, PDF, TXT"})`
    → `{"exitoso":true,"resultado":"Control 17042287 modificado exitosamente"}`.
  - `modificar_control(170421171, 1704259, {TITULO: "Formatos permitidos: JPG, PNG, PDF, TXT"})` →
    `{"exitoso":true,"resultado":"Control 1704259 modificado exitosamente"}`.
  - `compilar_y_previsualizar` sobre los 3 formularios → `exitoso: true` en los 3. Verificado en
    frío con `grep` sobre `form.html`: los 3 `<label>` ahora muestran
    `Formatos permitidos: JPG, PNG, PDF, TXT`.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): crear o actualizar
  `playwright/specs/detalleTicket.spec.js`, `playwright/specs/detalleTicketInterno.spec.js` y
  `playwright/specs/emisionreclamo.spec.js` (o el spec existente de cada formulario si ya hay
  uno) cubriendo: el modal/input ya no muestra botón "Agregar", seleccionar un archivo lo sube
  automáticamente y aparece en la grilla de adjuntos, y (solo en `emisionreclamo`) guardar el
  ticket con un archivo recién seleccionado no abre ningún modal de adjunto pendiente.
  - `detalleTicket.spec.js`/`detalleTicketInterno.spec.js`: se quitaron los `.click()` sobre
    `#BTN_AGREGAR_AD`/`#BTN_AGREGAR_ADJ` ya eliminados (3 tests existentes que dependían de ese
    paso) y se agregó un `test.describe` nuevo por formulario cubriendo
    `modal-adjuntar-archivo-sin-boton` (clase `modal-md`, ausencia del botón, upload automático).
  - `emisionreclamo.spec.js`: se reescribió el describe completo
    `alerta de adjunto pendiente al guardar` (toda esa suite testeaba la capability ya `REMOVED`
    — modal `#modal-adjunto-pendiente`, botones `#CONTROL_FORM_170772646/647` — que ya no existen)
    por tests de los requirements `ADDED` de la misma capability: upload automático sin bloquear
    "Guardar", ausencia del modal/botón, e input/grilla en paneles separados.
  - `node --check` sobre los 3 archivos: sin errores de sintaxis.
  - **Corridos los tests nuevos/modificados** (con confirmación explícita del desarrollador, `-g`
    para filtrar por título en vez de la suite completa, toolchain externo
    `node .../@playwright/test/cli.js`):
    - `detalleTicket.spec.js`/`detalleTicketInterno.spec.js` (6 tests c/u: el `.txt` del composer,
      "Ver"/"Borrar" de la grilla precargada, y las 3 del describe nuevo
      `modal-adjuntar-archivo-sin-boton`) → **8/8 passed** en total tras un fix adicional (ver
      abajo); una corrida en paralelo (`--workers=2`) mostró 1 falla por flakiness (recurso
      compartido entre workers), confirmada como tal al pasar en una corrida aislada posterior.
    - `emisionreclamo.spec.js` (las 8 tests de los 2 `describe` reescritos) → **8/8 passed**.
    - **Bug preexistente encontrado y corregido** (no introducido por este change, pero vivía en el
      mismo helper `agregarAdjuntoStaging` que tuve que tocar para quitar el `.click()` del botón
      eliminado): en `detalleTicket.spec.js`/`detalleTicketInterno.spec.js`, los tests "Ver"/
      "Borrar" (`ba-fix-boton-ver-adjuntos`) nunca abrían el modal `#modal-adjuntar-archivos` antes
      de interactuar con la grilla de adjuntos ya subidos (`#CONTROL_FORM_1704290`/`17042289`, que
      vive DENTRO de ese modal) — el modal arranca oculto (`display:none` vía la clase Bootstrap
      `modal`, recién se muestra con `$("#modal-adjuntar-archivos").show()` al clickear
      `#BUTTON_ADJ_ARCHIVOS`). Confirmado con un `page.locator(...).isVisible()` de diagnóstico
      (modal: `false`) antes de agregar el fix. Se agregó esa apertura al helper en ambos
      archivos, condicionada (`if (!isVisible())`) para no reabrir si el test ya lo abrió antes.
- [x] 5.2 Verificación manual: en `detalleTicket` y `detalleTicketInterno`, abrir el modal
  "Adjuntar archivo" y confirmar visualmente tamaño `modal-md`, ausencia de botón "Agregar" y
  upload automático — pedir confirmación del desarrollador (captura o descripción explícita de lo
  visto).
  - Confirmado por el desarrollador (2026-11-24): verificó a mano y quedó como debía.
- [x] 5.3 Verificación manual: en `emisionreclamo` (cliente, :19090, doble login
  `PRUEBASTICKET`/`1` según `project_login_test_cliente`), confirmar visualmente la nueva
  ubicación del input debajo de Descripción, el panel propio de la grilla, la ausencia del botón
  "Agregar" y que guardar con un adjunto recién seleccionado no abre ningún modal — pedir
  confirmación del desarrollador (captura o descripción explícita de lo visto).
  - Confirmado por el desarrollador (2026-11-24), incluyendo los ajustes pedidos sobre la marcha
    (grilla anidada en el panel general, `col-12`, texto fijo de ayuda) — verificó a mano y quedó
    como debía.
