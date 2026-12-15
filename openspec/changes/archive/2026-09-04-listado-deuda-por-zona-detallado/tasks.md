## 1. Confirmar dependencias reusables (antes de crear nada)

- [x] 1.1 Buscar (máx. 1-2 intentos, `search_objects`/`listar_webservices` con filtro puntual, o
      revisar `dependencias/dependencias.json` de otros formularios) si ya existen webservices para
      `PROC_LIST_PADRON_COBRANZA` y `PROC_PADRON_COB_RESUMEN`. Si no existen, darlos de alta con
      `crear_webservice_desde_procedure` (idempotente) y linkearlos al formulario.
      **Hecho**: ambos ya existían (`PROC_LIST_PADRON_COBRANZA` cod. 1125853,
      `PROC_PADRON_COB_RESUMEN` cod. 1125854) — reutilizados y linkeados al formulario 1125813952
      vía `crear_webservice_desde_procedure`.
- [x] 1.2 Buscar de la misma forma si `genfiltro`, `InsertTablaTempFiltro` y
      `GENERAR_CUOTAS_PER_GRAL` ya están dados de alta como webservices (mecanismo reusado de otra
      pantalla del sistema). Si no están, darlos de alta con `crear_webservice_desde_procedure` sobre
      el procedure correspondiente y linkearlos al formulario.
      **Hecho**: los tres ya existían (`genfiltro` cod. 100081201, `InsertTablaTempFiltro` cod.
      10020737, `GENERAR_CUOTAS_PER_GRAL` cod. 111741350) — linkeados al formulario vía
      `linkear_webservice_formulario`. **Nota**: el parámetro real de `GENERAR_CUOTAS_PER_GRAL` es
      `FILTRO_CAT_CUOTAS` (plural), no `FILTRO_CAT_CUOTA` como decía este documento — se usa el
      nombre real al escribir el evento (ver design.md/spec, corregido).
- [x] 1.3 Buscar si ya existe un webservice o browser que liste `CAT_CUOTAS_PERIODICAS` para otra
      pantalla del sistema. Si existe, linkearlo. **Si no existe ninguno**: escribir el script SQL del
      SP nuevo `PROC_GET_CAT_CUOTAS_PERIODICAS` (SELECT simple sobre `CAT_CUOTAS_PERIODICAS`, con
      encabezado Nombre/Descripción/Última modificación y prefijo `PROC_GET_` por convención) en
      `db-scripts/listadoDeudaPorZonaDetallado/pendientes/PROC_GET_CAT_CUOTAS_PERIODICAS.sql` y
      mostrárselo al desarrollador — no ejecutarlo contra la base sin su confirmación explícita. Recién
      cuando el desarrollador confirme que lo aplicó (o el agente lo aplique tras la confirmación),
      mover el archivo a `aplicados/` con prefijo `AAAAMMDD-` y dar de alta el webservice sobre ese SP.
      **Hecho**: ya existía `PROC_GET_CAT_CUOTAS_PERIODICAS` (webservice cod. 100081085), devuelve
      `COD_CAT_CUOTA_PERIODICA`/`CATEGORIA` — no hizo falta SP nuevo. Linkeado al formulario.
- [x] 1.4 Buscar si el reporte `listadoDeudaPorZonaDetallado` (`.mrt`) ya existe como Reporte Web
      linkeable; si existe, linkearlo como dependencia del formulario.
      **Hecho**: reporte cod. 112585 ya existía con `PROC_LIST_PADRON_COBRANZA`/
      `PROC_PADRON_COB_RESUMEN` como datasets — linkeado al formulario tras confirmación explícita
      del desarrollador (requerida por la propia tool `linkear_reporte_formulario`).
- [x] 1.5 Verificar (con el desarrollador o `extract_ddl`) que la versión de `PROC_LIST_PADRON_COBRANZA`
      con el campo `PERIODOS` ya esté compilada en la base de destino — prerequisito de despliegue, no
      un cambio a aplicar desde este change.
      **Hecho**: confirmado vía `extract_ddl` — `PROC_LIST_PADRON_COBRANZA` en PLENITEST ya devuelve
      `PERIODOS VARCHAR(2000)`.

## 2. Controles del formulario

- [x] 2.1 `crear_control`: input de fecha `fecha_desde` ("Fecha Desde").
- [x] 2.2 `crear_control`: input de fecha `fecha_hasta` ("Fecha Hasta").
- [x] 2.3 `crear_control`: botón `BTN_IMPRIMIR` ("Imprimir").
- [x] 2.4 `crear_control`: grilla `GRILLA_CATEGORIAS`, con sus columnas (incluyendo
      `COD_CAT_CUOTA_PERIODICA`) vía `agregar_columna_grilla`, y selección múltiple de filas
      habilitada.
      **Hecho**: `SELGRID` (cod. 11258211) con columnas `COD_CAT_CUOTA_PERIODICA` (clave primaria,
      oculta) y `CATEGORIA`, y propiedad `MULTISELECCION: 1` en el control. Verificado en `form.html`
      que esa propiedad por sí sola no genera ningún `data-multiseleccion` ni wiring visible — se
      mantiene además la llamada `FuncionesGrillas.modoMultiseleccion(true, "GRILLA_CATEGORIAS")` en
      el evento `onLoad` (task 3.1), tal como preveía design.md, para garantizar el comportamiento en
      runtime.
- [x] 2.5 Confirmar si el formulario ya provee un elemento `#spinner` reusable en su shell base; si
      no, agregarlo con `crear_control`.
      **Hecho**: el shell base de este formulario no traía spinner propio — se agregó un control tipo
      "Pantalla de cargando" (`COD_TIPO_CONTROL 38`) con `ID: spinner`.

## 3. Evento: carga inicial de la grilla de categorías

- [x] 3.1 `crear_evento_formulario` (`onLoad`): ejecuta el webservice que lista
      `CAT_CUOTAS_PERIODICAS` (el linkeado en la tarea 1.3) y vuelca el resultado en
      `GRILLA_CATEGORIAS` con `FuncionesGrillas.llenarGrilla`.
      **Hecho**: `onLoad` ejecuta `PROC_GET_CAT_CUOTAS_PERIODICAS`, llena la grilla y llama
      `FuncionesGrillas.modoMultiseleccion(true, "GRILLA_CATEGORIAS")` (necesario en runtime pese a
      la propiedad `MULTISELECCION` del control — ver nota en 2.4).

## 4. Evento: click en "Imprimir" (genera cuotas pendientes y luego emite el reporte)

- [x] 4.1 `crear_evento_control` en `BTN_IMPRIMIR` (click), un único evento que:
      1. Si `fecha_hasta` está vacío, `BSAlert("Debe seleccionar una fecha.")` y cortar (no ejecuta
         ningún webservice ni el reporte).
      2. Leer filas seleccionadas de `GRILLA_CATEGORIAS` (`DataTable().rows({selected:true})`).
      3. Mostrar `#spinner` (cubre todo el proceso combinado, generación + impresión).
      4. Ejecutar `genfiltro` (sin parámetros) para obtener el código de filtro.
      5. Si hay selección, por cada fila ejecutar `InsertTablaTempFiltro` con `CLAVE_UNICA` =
         `COD_CAT_CUOTA_PERIODICA` de la fila y `FILTRO` = código obtenido.
      6. Ejecutar `GENERAR_CUOTAS_PER_GRAL` con `FECHA_HASTA_EMISION` = `fecha_hasta` formateada a
         `YYYY-MM-DD`, y `FILTRO_CAT_CUOTAS` = código obtenido solo si hubo selección (omitido si no
         hubo selección, nunca `null` explícito).
      7. Si la generación fue exitosa: sin mostrar ningún aviso intermedio, ejecutar directamente el
         reporte `listadoDeudaPorZonaDetallado` vía `ReporteJKMT`/`ReportesJKMT` (verificar grafía
         real del objeto en runtime antes de escribir el evento), pasando `FECHA_DESDE`/`FECHA_HASTA`
         desde `fecha_desde`/`fecha_hasta`, `FECHA_PUNITORIO: undefined` (sin punitorio, confirmado),
         y `COD_CAT_CUOTA_PERIODICA`/`COD_ENTIDAD_CONVENIO` sin enviar; recién ahí ocultar `#spinner`.
      8. En cualquier error de los webservices de generación: ocultar `#spinner`, notificar con
         `BSNotify(mensaje genérico, "error")` (logueando el detalle real con `console.error`, nunca
         el error crudo al usuario), y **no** ejecutar el reporte.
      **Hecho**, con ajustes sobre lo previsto:
      - Grafía real confirmada en código de producción del repo (`eventos/*FORM_SCRIPTS.js` de otros
        formularios): `ReporteJKMT.stimulsoft(...)` (minúscula) — no `ReportesJKMT.Stimulsoft`.
      - Selección leída con `FuncionesGrillas.seleccionado("GRILLA_CATEGORIAS")` (API documentada del
        propio sistema) en vez de manipular `DataTable().rows({selected:true})` a mano.
      - `<input type="DATE">` ya devuelve `YYYY-MM-DD` nativo en `.val()`, sin formateo adicional.
      - `FECHA_PUNITORIO`/`COD_CAT_CUOTA_PERIODICA`/`COD_ENTIDAD_CONVENIO` van directamente omitidos
        del objeto de parámetros del reporte (no como clave con valor `undefined`) — así lo exige la
        convención del repo ("nulos como campo omitido, nunca `null`/`undefined` explícito").
      - La lógica completa vive en una función (`generarCuotasPendientesYEmitirReporte`) declarada en
        el evento global `SCRIPTS` del formulario; el evento `click` de `BTN_IMPRIMIR` solo la invoca
        — por convención del repo ("los eventos solo llaman funciones, sin lógica extensa inline").
      - **Excepción documentada** a la convención "prohibido invocar el mismo webservice en loop":
        el paso 5 sí llama `InsertTablaTempFiltro` una vez por categoría seleccionada. No hay
        parámetro `BLOB`/bulk en ese procedure (`PROC_INSERT_TABLA_TEMP_FILTRO`, ver DDL) y crear uno
        nuevo está fuera de alcance (Non-Goal: no se diseñan SPs nuevos). Es además el mecanismo tal
        cual reusado de otra pantalla ya existente del sistema (código de referencia aportado por el
        desarrollador, ver design.md), acotado a la cantidad de categorías seleccionadas (catálogo
        chico, no un listado de registros de negocio).
      - **Ajuste post-verificación manual (7.1)**: `ReporteJKMT.stimulsoft(..., modal)` se llamaba con
        `modal=true` (abre en el `#modal-reporte` compartido de la plataforma). El desarrollador
        detectó que ese modal muestra el reporte cortado a la mitad de alto — comportamiento del
        shell compartido a todos los ABMs, fuera del HTML/CSS propio de este formulario y fuera de
        alcance de este change (no se toca el `.mrt` ni el shell). Se decidió con el desarrollador
        evitar el modal directamente: `modal=false`, así el reporte abre en una pestaña nueva
        (`window.open`, ver `api/cReporteJKMT.js`). Recompilado (`compilar_y_previsualizar`,
        `formId` **solo numérico** `1125813952` — con el nombre completo del folder la tool devuelve
        error de formato).

## 5. Compilación y verificación

- [x] 5.1 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`.
      **Hecho** — nota de entorno: las primeras 6 llamadas a `crear_control` devolvieron
      `exitoso:false` ("No se obtuvo ID del nuevo control") pese a que los controles sí se crearon
      en base (confirmado por el desarrollador y verificado tras compilar) — bug conocido de esa
      tool en esta instancia, no bloqueó el avance.
- [x] 5.2 Releer `form.json`/`form.html` en frío (buscar los IDs puntuales: `fecha_desde`,
      `fecha_hasta`, `BTN_IMPRIMIR`, `GRILLA_CATEGORIAS`) y confirmar que cada control aparece con
      las propiedades esperadas.
      **Hecho**: los 5 controles y sus 3 eventos (`FORM_onLoad`, `FORM_SCRIPTS`,
      `BTN_IMPRIMIR_CLICK`) confirmados en `form.json`/`form.html`/`eventos/eventos.json` frescos.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear `playwright/specs/listadoDeudaPorZonaDetallado.spec.js` cubriendo:
      - Click en `BTN_IMPRIMIR` sin `fecha_hasta` cargada: debe bloquear con `BSAlert` y no invocar
        ningún webservice ni el reporte.
      - Click en `BTN_IMPRIMIR` con una o más categorías seleccionadas en `GRILLA_CATEGORIAS`:
        secuencia `genfiltro` → `InsertTablaTempFiltro` (una vez por fila seleccionada) →
        `GENERAR_CUOTAS_PER_GRAL` con `FILTRO_CAT_CUOTAS` presente → ejecución del reporte con
        `FECHA_PUNITORIO` sin enviar valor con punitorio.
      - Click en `BTN_IMPRIMIR` sin ninguna categoría seleccionada: `GENERAR_CUOTAS_PER_GRAL` se
        llama sin `FILTRO_CAT_CUOTAS`, y el reporte igual se ejecuta después.
      - Si falla algún webservice de generación: se notifica el error y el reporte NO se ejecuta.
      - Carga inicial: `GRILLA_CATEGORIAS` se llena con las categorías de `CAT_CUOTAS_PERIODICAS`.
      **Hecho — 5/5 tests en verde** contra la instancia PLENITEST real (`npm test -- specs/
      listadoDeudaPorZonaDetallado.spec.js`, corrido desde la ruta real del checkout, nunca desde
      `Z:\...`). Hallazgos durante el corrido:
      - `playwright/helpers/login.js` (compartido) no manejaba un modal bloqueante "Seleccione una
        Caja" que PLENITEST muestra tras loguear al usuario default — se agregó manejo genérico
        (click en "Continuar" si el modal aparece, sin fallar si no aparece) con confirmación
        explícita del desarrollador, ya que es un cambio a infraestructura compartida de testing.
      - `<input type="DATE">` requiere formato ISO (`YYYY-MM-DD`) en `page.fill`, no `DD/MM/YYYY`.
      - La celda de selección de `GRILLA_CATEGORIAS` (extensión DataTables Select) es un
        `<td class="select-checkbox">` sin `<input>` real — se selecciona con `.click()` en la
        celda, no `.check()` sobre un checkbox.
      - `CAT_CUOTAS_PERIODICAS` en PLENITEST tiene ~7.500 registros reales; el escenario "sin
        selección" (`GENERAR_CUOTAS_PER_GRAL` sin filtro, recorre todas las categorías) tardó ~10s
        en este corrido — se subió el timeout de esa aserción puntual a 90s.
      - **Actualización tras 7.1** (ver nota en tarea 4.1): al pasar `ReporteJKMT.stimulsoft` a
        `modal=false`, los 3 tests que antes verificaban `#modal-reporte`/`#modal-reporte-iframe`
        se reescribieron para esperar `page.waitForEvent('popup')` y verificar la URL de esa pestaña
        nueva en su lugar. **Re-corrido completo: 5/5 en verde** (`node playwright/run-tests.js
        specs/listadoDeudaPorZonaDetallado.spec.js`, ~49s).

## 7. Verificación manual

- [x] 7.1 Imprimir el reporte con un rango de fechas conocido y confirmar (con captura) que las 7
      columnas del resumen y las 10 del detalle salen completas, en horizontal, sin recorte, y que
      "PER. ADEUDADOS" muestra los períodos impagos de cada afiliado.
      **Hecho**, con dos hallazgos reales del desarrollador durante esta verificación (no
      encontrados por los tests automatizados, que usan rangos de fecha acotados):
      - `PROC_LIST_PADRON_COBRANZA` tiraba `arithmetic exception... string right truncation
        expected length 2000, actual 2005` — el parámetro de salida `PERIODOS` (`VARCHAR(2000)`)
        se desbordaba con afiliados con muchos períodos adeudados. Corregido vía
        `db-scripts/listadoDeudaPorZonaDetallado/aplicados/20260904-ampliar-periodos-proc-list-
        padron-cobranza.sql` (`PERIODOS VARCHAR(5000)`), aplicado por el desarrollador y confirmado.
      - El modal compartido de la plataforma (`#modal-reporte`, ver `api/cReporteJKMT.js`) mostraba
        el reporte cortado a la mitad de alto — comportamiento del shell común a todos los ABMs, no
        de este formulario. Se resolvió evitando el modal: `ReporteJKMT.stimulsoft(..., modal=false)`
        abre el reporte en una pestaña nueva en su lugar (ver nota en tarea 4.1).
      Con ambos fixes aplicados, confirmado por el desarrollador: reporte completo, sin recorte,
      "PER. ADEUDADOS" con los períodos impagos.
- [x] 7.2 Seleccionar una o más categorías en `GRILLA_CATEGORIAS`, para un afiliado que no tuviera
      la cuota generada, hacer click en "Imprimir" y confirmar que aparece correctamente en el
      reporte de deuda (la generación ocurrió internamente antes de emitirse el reporte).
      **Hecho** — confirmado por el desarrollador en PLENITEST real.
- [x] 7.3 Hacer click en "Imprimir" sin seleccionar ninguna categoría y confirmar que se generan las
      cuotas de todas las categorías igual.
      **Hecho** — confirmado por el desarrollador en PLENITEST real.
