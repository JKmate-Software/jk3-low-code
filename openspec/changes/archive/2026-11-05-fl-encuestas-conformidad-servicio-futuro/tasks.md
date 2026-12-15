## 1. Base de datos

- [x] 1.1 Crear `PROC_GET_ENCUESTAS_CONF_SER_FUT` ejecutando
      `db-scripts/encuestas_conf_ser_fut/pendientes/proc-get-encuestas-conf-ser-fut.sql`
      (confirmación explícita del desarrollador antes de aplicar, vía `firebird-desarrollo` o a
      mano en DESARROLLO).

## 2. Formulario y controles

- [x] 2.1 Crear el formulario `abm/encuestas_conf_ser_fut` ("Encuestas Conformidad Servicio
      Futuro") con `crear_formulario`. -- ya existía, tomado como `1125813956-encuestasConfSerFut`
      (`PROCESO` real `abm/encuestasConfSerFut`); `crear_formulario` fallaba con error genérico
      sin crear nada, confirmado por el desarrollador que el proceso ya estaba dado de alta.
- [x] 2.2 Crear los 3 filtros con `crear_control`: `fechaDesde` (DATEPICKER), `fechaHasta`
      (DATEPICKER), `codigoServicio` (INPUT TEXT -- `SERVICIO_SEPELIO.CODIGO` es alfanumérico,
      `VARCHAR(10)`, no INPUT INT).
- [x] 2.3 Crear el botón "Buscar" (`btnBuscar`) con `crear_control`.
- [x] 2.4 Crear la grilla de resultados `gridEncuestasConfServ` (SELGRID, `COD_TIPO_CONTROL` 20 --
      GRID-01, este formulario no es ABM) con `crear_control`.
- [x] 2.5 Agregar las columnas de `gridEncuestasConfServ` con `agregar_columna_grilla`: botón
      "servicio", Código (texto), Fallecido (texto), Fecha de cierre (fecha). Corrección post-review:
      `FECHA_CIERRE` llegaba como timestamp ISO crudo (`2026-11-05T12:07:44.704`); se formatea a
      `DD/MM/YYYY HH:mm` en JS (`formatearFechaCierre` en `FORM_SCRIPTS`, mismo patrón que
      `formatearSalidaFechaHora` de `funeraria_calendario_cierre`) antes de llenar la grilla.
- [x] 2.6 `compilar_y_previsualizar` y releer `form.json`/`form.html` en frío para confirmar que
      el formulario y los 5 controles existen.

## 3. Webservices y dependencias

- [x] 3.1 Dar de alta el webservice `PROC_GET_ENCUESTAS_CONF_SER_FUT` con
      `crear_webservice_desde_procedure` y linkearlo al formulario.
- [x] 3.2 Linkear el webservice existente `Get_Serv_Sep_Fecha` (ya usado por
      `1125813940-funeraria_calendario_cierre`) a este formulario con
      `linkear_webservice_formulario`. -- la decisión final del botón "servicio" (4.2) no lo
      termina usando; queda linkeado pero sin uso real, ver `design.md` ("Decisions").
- [x] 3.3 Confirmar que `dependencias/dependencias.json` del formulario nuevo lista ambos
      webservices.

## 4. Eventos

- [x] 4.1 Evento de `btnBuscar` (`crear_evento_control`, click): llama a
      `PROC_GET_ENCUESTAS_CONF_SER_FUT` con `P_FECHA_DESDE`/`P_FECHA_HASTA`/
      `P_CODIGO_SERVICIO_SEPELIO` tomados de los filtros (vacíos como `undefined`, nunca `null`
      explícito) y vuelca el resultado en `gridEncuestasConfServ` con
      `FuncionesGrillas.llenarGrilla`.
- [x] 4.2 Evento de la columna botón "servicio" -- decisión final revisada con el desarrollador
      (ver `design.md`/`proposal.md`): NO reutiliza `Get_Serv_Sep_Fecha`/sesión/`consulta_serv_sepelio`.
      `abrirServicioSepelio(objeto)` en `FORM_SCRIPTS` toma `$(objeto).data("info").fila.COD_SERVICIO_SEPELIO`
      y abre `/abm/funeraria_formularios_checklist?COD_SERVICIO_SEPELIO=<código>` directo con
      `window.open(..., "_blank")`, sin llamadas a webservice. Ya implementado y compilado.
      Pendiente la parte visual: `modificar_columna_grilla` con propiedad `TEXTO` (HTMLBOX estático
      con el botón `onclick="abrirServicioSepelio(this)"`, igual mecanismo que la columna SERVICIO
      de `funeraria_calendario_cierre`) no persiste vía MCP -- probado 2 veces, `HTML_CONTROL` queda
      vacío en `form.html` tras compilar. El desarrollador va a setear `TEXTO` a mano en el IDE con
      ese HTML. Había un workaround con `onPintarCelda` (tipo 4000, válido para columnas de SELGRID)
      renderizando el botón dinámicamente; quedó neutralizado (`return undefined;`, no se puede
      borrar un evento vía MCP) para no competir con el `HTML_CONTROL` una vez cargado a mano.
      Confirmado por el desarrollador (ver 5.3): con `TEXTO` cargado, el botón renderiza,
      `$(objeto).data("info")` resuelve la fila y abre el checklist con el código correcto.
- [x] 4.3 `compilar_y_previsualizar` y releer en frío los eventos creados (`eventos/*.js`) antes
      de dar la tanda por terminada.

## 5. Testing

- [x] 5.1 Agregar `abm/encuestas_conf_ser_fut` a `playwright/formularios.json` -- queda cubierto
      por el smoke genérico (`playwright/specs/_smoke.spec.js`), sin spec propio: no necesita un
      paso previo (solapa, modal) que el genérico no pueda inferir. Entrada agregada como
      `proceso: "encuestasConfSerFut"` (sin guiones bajos -- es el `PROCESO` real del formulario
      ya existente, no el nombre `abm/encuestas_conf_ser_fut` asumido en la propuesta).
- [x] 5.2 Testing automatizado (Playwright): corrido como `npm test -- -g "encuestasConfSerFut"
      --project=PLENITEST` desde el real path de DESARROLLO (toolchain/`playwright/local/` solo
      están ahí, ver memoria `playwright-toolchain-real-path`). Único fallo:
      `pageerror: google is not defined`, confirmado preexistente en toda la suite (no regresión).
      El snapshot de la página confirma el formulario abierto con los 5 controles en el orden
      correcto (Fecha Desde, Fecha Hasta, Código de Servicio, Buscar, grilla con sus 5 columnas) --
      detectado y corregido en el camino un `ORDEN` desprolijo entre los controles raíz
      (`fechaDesde` quedó en `ORDEN 5` tras crearlo primero) con `modificar_control`.
- [x] 5.3 Verificación manual (desarrollador): cargar al menos un servicio cerrado de prueba,
      confirmar que aparece al buscar por rango de fechas y por código, y que el botón "servicio"
      abre `/abm/funeraria_formularios_checklist?COD_SERVICIO_SEPELIO=<código>` con el servicio
      correcto. Confirmado por el desarrollador.
