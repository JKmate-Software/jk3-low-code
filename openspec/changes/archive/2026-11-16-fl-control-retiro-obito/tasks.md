## 1. Base de datos (scripts en `db-scripts/observacionesRetiroExtinto/`)

- [x] 1.1 Extraer el DDL actual de `SERVICIO_SEPELIO` con `firebird-desarrollo`/isql antes de
      alterarla; confirmar con el desarrollador y aplicar
      `pendientes/alter-servicio-sepelio-imagenes-retiro.sql` (agrega `IMAGEN_MARCAS_CUERPO`,
      `IMAGEN_FIRMA_RETIRA`, `ACLARACION_RETIRA`). Rollback ya preparado en
      `rollback/alter-servicio-sepelio-imagenes-retiro-rollback.sql`. Aplicado 2026-11-16,
      `aplicados/20261116-alter-servicio-sepelio-imagenes-retiro.sql`.
- [x] 1.2 Confirmar y aplicar `pendientes/proc-get-encab-retiro-sepelio.sql`
      (`PROC_GET_ENCAB_RETIRO_SEPELIO`). Aplicado 2026-11-16,
      `aplicados/20261116-proc-get-encab-retiro-sepelio.sql`.
- [x] 1.3 Confirmar y aplicar `pendientes/proc-upd-retiro-sepelio.sql` (`PROC_UPD_RETIRO_SEPELIO`).
      Aplicado 2026-11-16, `aplicados/20261116-proc-upd-retiro-sepelio.sql`.

No hace falta ningún script nuevo para la grilla de indumentaria: reusa
`PROC_GET_INDUMENTA_X_SSE`, `PROC_GRABAR_DEVOL_SEMI_INDUM` y `PROC_GRAB_SERV_SEP_IND_REAL`, ya
aplicados y en uso por `abm/indumentaria` (`1000110356-indumentaria`).

- [x] 1.4 (hallado durante la prueba end-to-end, no estaba en el plan original) Corregir
      `IMAGEN_MARCAS_CUERPO`/`IMAGEN_FIRMA_RETIRA`: se habían creado como `BLOB SUB_TYPE 0`
      (binario), lo que rompe el guardado/lectura vía webservice (ver design.md Decisión 2 y BD-02
      en `docs/convenciones/preferencias-formularios.md`). Recreadas como `BLOB SUB_TYPE 1` (texto)
      y los 2 procedures ajustados. Aplicado 2026-11-16,
      `aplicados/20261116-fix-imagenes-retiro-blob-subtype-texto.sql`.
- [x] 1.5 (pedido del desarrollador tras revisar en el navegador, no estaba en el plan original)
      Las observaciones del cuerpo no van en `SERVICIO_SEPELIO.OBSERV_RETIRA` - esa columna la usa
      el circuito de logística de retiro/despacho (`PROC_GET_DATOS_RETIRO_EXTINTO`) y pisarla
      mezclaba dos cosas distintas. Se agregó `SERVICIO_SEPELIO.OBSERV_CUERPO_RETIRO` propia de
      este control, y se actualizaron los 2 procedures, los 2 webservices (SQL directo) y el JS
      (`onLoad`, `BTN_GUARDAR_CLICK`) para usarla. Verificado en DESARROLLO: guarda en la columna
      nueva sin tocar `OBSERV_RETIRA`. Aplicado 2026-11-16,
      `aplicados/20261116-add-observ-cuerpo-retiro.sql`.

## 2. Webservices (tools MCP `crear_webservice_desde_procedure`/`linkear_webservice_formulario`)

- [x] 2.1 Crear webservice sobre `PROC_GET_ENCAB_RETIRO_SEPELIO` y linkearlo a
      `observacionesRetiroExtinto`. Creado, `COD_METODO_WEBSERVICE` 1125873. **Ajustado luego**
      (ver design.md Decisión 6): el procedure no sirve para leer los 2 BLOB grandes - el SSQL del
      webservice se reescribió a mano como `SELECT` directo sobre `SERVICIO_SEPELIO` (tipo
      `DATASET_SQL`), el procedure queda sin usar por este webservice.
- [x] 2.2 Crear webservice sobre `PROC_UPD_RETIRO_SEPELIO` y linkearlo. Creado, `COD_METODO_WEBSERVICE`
      1125874. **Ajustado luego**, mismo motivo: SSQL reescrito como `UPDATE` directo sobre
      `SERVICIO_SEPELIO` (tipo `DATASET_SQL`), procedure sin usar por este webservice. Parámetros
      `P_IMAGEN_MARCAS_CUERPO`/`P_IMAGEN_FIRMA_RETIRA` reclasificados de `Binary` a `Text`.
- [x] 2.3 Linkear a `observacionesRetiroExtinto` los 4 webservices ya existentes que usa
      `abm/indumentaria` (ver `1000110356-indumentaria/dependencias/dependencias.json` para el
      nombre exacto y confirmar antes con `consultar_webservice_por_nombre`): `getIndumentariaXServSepelio`
      (10020294), `grabarDevolSemiFormIndum` (10020295), `grabarServSepIndumentaria` (10020297),
      `getProximoCodGenerador` (10020296). Los 4 linkeados.

## 3. Encabezado (controles de solo lectura)

- [x] 3.1 `crear_control` para los 7 campos de solo lectura del encabezado (número de servicio,
      fecha, hora, fallecido, ciudad, chofer, acompañante) - STATIC o INPUT TEXT deshabilitado,
      según `docs/convenciones/preferencias-formularios.md`. INPUT TEXT (controles 11258292-98),
      deshabilitados por JS en `onLoad` (no hay propiedad backend de disabled en el esquema).
- [x] 3.2 `crear_evento_formulario` para `FORM_ONLOAD`: leer `COD_SERVICIO_SEPELIO` del querystring
      con `RequestJKMT`, llamar al webservice de 2.1 (`WebserviceJKMT.Ejecutar()`) y pintar los 7
      controles de 3.1. Si `RESULTADO = 0`, mostrar `MENSAJE_ERROR` con `BSAlert()`.

## 4. Lienzo de marcado del cuerpo

- [x] 4.1 `crear_control` HTMLBOX con la imagen de silueta de fondo y un `<canvas>` superpuesto para
      el dibujo (ver proposal.md, PDF modelo). `HTMLBOX_CUERPO` (11258305): imagen real extraída del
      PDF modelo (`extracted_1_Image22.jpg`, 577x913), reducida a blanco/negro 320x506 (~2.5KB) y
      embebida como `data:image/png;base64,...` + `<canvas id="canvasCuerpo">` superpuesto + botón
      "Limpiar marcas".
- [x] 4.2 `crear_control` INPUT HIDDEN para la imagen resultante (base64 PNG) del canvas del cuerpo.
      `HDN_IMG_CUERPO` (11258306).
- [x] 4.3 JS en `FORM_SCRIPTS.js`: función reusable de dibujo sobre `<canvas>` con eventos `pointer*`
      (sin librerías externas - regla de red JS del repo), usada tanto para este canvas como para el
      de firma (tarea 6.1). Al guardar (tarea 7.1), exportar con `toDataURL('image/png')` al INPUT
      HIDDEN de 4.2. Implementado en el evento global `SCRIPTS` del formulario
      (`inicializarCanvasDibujo`/`limpiarCanvasDibujo`/`cargarImagenEnCanvas`/`exportarCanvasBase64`/
      `soloBase64`).
- [x] 4.4 Si el formulario se reabre con un `COD_SERVICIO_SEPELIO` que ya tiene
      `IMAGEN_MARCAS_CUERPO` guardada, precargarla como fondo del canvas al `FORM_ONLOAD`. Hecho en
      `onLoad` vía `PROC_GET_ENCAB_RETIRO_SEPELIO` (ampliado en la task 1.2 para devolver también
      `IMAGEN_MARCAS_CUERPO`/`IMAGEN_FIRMA_RETIRA`/`OBSERV_CUERPO_RETIRO`/`ACLARACION_RETIRA`).
- [x] 4.5 (pedido del desarrollador tras revisar en mobile, no estaba en el plan original) El
      contenedor del lienzo usaba `width`/posiciones en píxeles fijos con solo `max-width:100%` -
      en pantallas angostas el canvas interno se desbordaba y quedaba desfasado. Pasado a
      `aspect-ratio` + posiciones en porcentaje (cuerpo y firma, tarea 6.1) para que escalen juntos.

## 5. Observaciones del cuerpo

- [x] 5.1 `crear_control` TEXTAREA para las observaciones del cuerpo. `TXT_OBSERV_CUERPO` (11258307).
- [x] 5.2 En el `FORM_ONLOAD` (tarea 3.2) o en el webservice de 2.1, precargar este TEXTAREA con
      `SERVICIO_SEPELIO.OBSERV_CUERPO_RETIRO` si el servicio ya tiene una observación guardada.
      Hecho en `onLoad` con el mismo `PROC_GET_ENCAB_RETIRO_SEPELIO` ampliado. Columna propia
      (task 1.5), nunca `OBSERV_RETIRA` (la usa otro circuito).

## 6. Firma y aclaración

- [x] 6.1 `crear_control` HTMLBOX con un `<canvas>` en blanco para la firma, reusando la función de
      dibujo de la tarea 4.3. `HTMLBOX_FIRMA` (11258308): `<canvas id="canvasFirma">` + botón
      "Limpiar firma".
- [x] 6.2 `crear_control` INPUT HIDDEN para la imagen de la firma (base64 PNG). `HDN_IMG_FIRMA`
      (11258309).
- [x] 6.3 `crear_control` INPUT TEXT para la aclaración del familiar responsable. `TXT_ACLARACION`
      (11258310).

## 7. Guardado final

- [x] 7.1 `crear_evento_control` (BUTTON "Guardar") o `crear_evento_formulario`: juntar los valores
      de los INPUT HIDDEN de imágenes (4.2, 6.2), el TEXTAREA de observaciones (5.1) y el INPUT TEXT
      de aclaración (6.3), y llamar al webservice de 2.2 (`PROC_UPD_RETIRO_SEPELIO`). Mostrar
      confirmación con `BSNotify()`/`BSAlert()` según `RESULTADO`. Botón `BTN_GUARDAR` (11258311).

## 8. Grilla de indumentaria (adaptar el circuito de `abm/indumentaria`)

- [x] 8.1 `crear_control` SELGRID para la grilla (nunca DATAGRID - este formulario no es ABM,
      GRID-01), con las mismas columnas visibles que `1000110356-indumentaria` salvo las de
      devolución (`CANT_DEVUELTA`, fechas de devolución - fuera de alcance, ver design.md
      Non-Goals): artículo (`DESCRIPCION`), cantidad recibida (`CANT_RECIBIDA`, clase `jk_Numero` -
      GRID-02), persona que recibe, observación, columna de acción "eliminar". `INDUMENTARIAS`
      (11258300).
- [x] 8.2 `agregar_columna_grilla` por cada columna de 8.1. 5 columnas (`EDITABLE: 1` salvo
      `ELIMINAR`, igual que la referencia).
- [x] 8.2b (hallado en revisión visual) Cada celda editable de la grilla trae su propio `<label>`
      con el título de columna, duplicando el header - visible en mi grilla pero no en la de
      referencia porque esa usa clases CSS propias (`col_recibida`, etc.) definidas en un `HTMLBOX`
      con `<style>` del propio formulario, no algo global. Agregado `HTML_ESTILOS_GRILLA`
      (`#INDUMENTARIAS .form-group label { display: none; }`).
- [x] 8.3 Copiar y adaptar a `eventos/*-FORM_SCRIPTS.js` de este formulario las funciones
      `agregarFila()`/`eliminarFilaIndumentaria()`/`llenarGrillaIndumentaria()` de
      `1000110356-indumentaria/eventos/1000110356-FORM_SCRIPTS.js`, recortando los campos de
      devolución y ajustando los IDs de columna al `COD_TIPO_CONTROL` 20 creado en 8.1. El alta de
      artículo usa el mismo browser `BrowserIndumentariaFormIndumentaria` que ya usa ese formulario
      (verificar que esté linkeado o linkearlo - `listar_browsers_del_formulario`). Browser linkeado
      (100201020); evento `ClickBuscar` en la columna `DESCRIPCION`.
- [x] 8.4 `crear_evento_control` del botón "Guardar" de la grilla: mismo flujo de
      `1000110356-100201125-GUARDAR_CLICK.js` (obtener `FILTRO` con `getProximoCodGenerador`, un
      `grabarDevolSemiFormIndum` por fila, luego `grabarServSepIndumentaria`, y recargar la grilla
      con `getIndumentariaXServSepelio`), con `COD_SERVICIO_SEPELIO` tomado del encabezado (tarea
      3.1) en vez de `$("#lblCodSerSep")`. Botón `BTN_GUARDAR_INDUMENTARIA` (11258302) ->
      `guardarIndumentaria()`.
- [x] 8.5 Llenar la grilla con lo ya cargado en el `FORM_ONLOAD` (tarea 3.2), vía
      `getIndumentariaXServSepelio`.

## 9. Compilación y verificación

- [x] 9.1 `compilar_y_previsualizar` y revisión en frío de `form.json`/`form.html` para todos los
      controles de las secciones 3 a 8 (protocolo obligatorio de `AGENTS.md` del formulario).
      Compilado OK; corregido en la primera pasada un `EDITABLE: 0` por defecto en las columnas de
      la grilla (quedaban no editables) antes de recompilar y confirmar.

## 10. Testing

- [x] 10.1 Agregar `observacionesRetiroExtinto` (codProceso 1125813958) a
      `playwright/formularios.json` si no está, para que el smoke suite genérico
      (`playwright/specs/_smoke.spec.js`) lo cubra (abre y controles responden). Agregada la entrada
      al manifiesto. **Falta correr** `npm test -- -g "observacionesRetiroExtinto"` - no hay
      `node_modules` del toolchain de Playwright instalado en esta instancia (según
      `playwright/README.md` el toolchain se instala en la carpeta real del repo, nunca vía `Z:\`);
      lo corre el desarrollador.
- [x] 10.2 Verificación manual (con captura): abrir el formulario con un `COD_SERVICIO_SEPELIO`
      real, confirmar que el encabezado autocarga, dibujar sobre el cuerpo y la firma, cargar al
      menos una fila de indumentaria, guardar, y reabrir para confirmar que todo persiste (incluido
      el marcado del cuerpo como imagen). Hecho con Claude in Chrome contra DESARROLLO
      (`COD_SERVICIO_SEPELIO` 60651): encabezado autocargó y quedó deshabilitado; se dibujó sobre
      el codo y se firmó; indumentaria ya tenía una fila cargada (ANILLO) de una prueba anterior del
      desarrollador; al guardar y recargar, el marcado del cuerpo, la firma y la aclaración
      persistieron. En el camino se encontró y corrigió el bug de BLOB SUB_TYPE (tasks 1.4, 2.1,
      2.2) - antes de esa corrección el guardado fallaba con
      `Unable to cast object of type 'System.String' to type 'System.Byte[]'`.
