# Tasks

Formulario: `JK3-ADA/Forms/1125813949-linksCuponesPagoZunda/` (leer su `AGENTS.md` antes de tocarlo).

## 1. Base de datos

- [x] 1.1 Aplicar `db-scripts/linksCuponesPagoZunda/pendientes/generar-codigo-cupon.sql` en DESARROLLO
      (crea `PROC_GET_CONF_COD_VALID_ZUNDA` y `PROC_GEN_COD_VALID_CUPON_ZUNDA`), con la confirmación
      y el registro en `aplicados/` de jkmate-apply (verificar: los dos SP aparecen en `RDB$PROCEDURES`)
- [x] 1.2 Probar los SP por `firebird-desarrollo` con una configuración con código, una inexistente
      (999999999) y `NULL`. `SELECT * FROM PROC_GET_CONF_COD_VALID_ZUNDA(...)` y
      `PROC_GEN_COD_VALID_CUPON_ZUNDA` sobre la configuración con código: los dos tienen que devolver
      `RESULTADO` = 0 con su mensaje, sin modificar datos. La generación exitosa se prueba en el grupo 4,
      desde el formulario. (2026-12-03: NULL e inexistente OK en los dos SP; GET sobre 635252 OK. En
      DESARROLLO ninguna configuración tiene código, así que el caso "ya tiene código" se prueba en 4.2.)

## 2. Webservices

- [x] 2.1 `crear_webservice_desde_procedure` con `PROC_GET_CONF_COD_VALID_ZUNDA` y con
      `PROC_GEN_COD_VALID_CUPON_ZUNDA`, linkeados al formulario 1125813949 (verificar con
      `consultar_parametros_webservice` que el parámetro se registró como `P_COD_CONFIGURACION`, y que
      los dos figuran en `dependencias/dependencias.json`)

## 3. Controles y eventos

Nota: la primera versión (DIV `divGenerarCodigo`, INPUT INT `txtNroSolicitud`, BUTTON `btnBuscarSolicitud`,
HTMLBOX `htmlResultadoSolicitud`, botón deshabilitado) se rehízo tras la revisión del desarrollador. Esos
controles se eliminaron con `eliminar_control`; sus eventos quedan huérfanos (no hay tool para borrarlos).
Las tasks describen el estado final.

- [x] 3.1 Antes de crear, confirmar por `firebird-desarrollo` que no existen controles (activos o
      inactivos) del proceso 1125813949 con los ID nuevos (verificar: el SELECT no devuelve filas)
- [x] 3.2 `crear_control` en la raíz: PANEL (11) `pnlGenerarCodigo`, título "Generar código de cupón",
      `col-md-12` (verificar: aparece en `form.json` tras compilar)
- [x] 3.3 `crear_control` dentro de `pnlGenerarCodigo`: INPUT SEARCH (34) `txtBuscarSolicitud`
      "Nro. solicitud" `col-md-3`; STATIC (6) `lblTitularSolicitud` "Titular" `col-md-4`; STATIC (6)
      `lblEstadoCodigo` "Código de cupón" `col-md-3`; BUTTON (25) `btnGenerarCodigo` "Generar código"
      `col-md-2` (movido desde el DIV con `mover_control`) (verificar: los cuatro en `form.json` con padre
      = PANEL)
- [x] 3.4 Renumerar `ORDEN` con `modificar_control`: en la raíz, `pnlGenerarCodigo` 1, `selCliente` 2,
      `selCodConfig` 3, `btnBuscar` 4, `GRID_CUPONES` 5; dentro del PANEL, `txtBuscarSolicitud` 1,
      `lblTitularSolicitud` 2, `lblEstadoCodigo` 3, `btnGenerarCodigo` 4 (verificar en `form.json`)
- [x] 3.5 Escribir el código completo de `eventos/1125813949-FORM_SCRIPTS.js` (conserva
      `copiarAlPortapapeles`, que usa la grilla) con `codSolicitudBuscada`, `limpiarResultadoSolicitud()`,
      `mostrarResultadoSolicitud(fila)`, `buscarSolicitudCupon()` y `generarCodigoCupon()` según design.md
      (decisiones 4-6, 8), con `BSAlert` en los tres caminos de fallo. Mensaje de éxito: "Código generado
      para la solicitud <n>. El link aparecerá en el listado cuando se emita la cuota."; tras el éxito el
      panel se vacía. Releer el archivo en frío y confirmar que quedó completo.
- [x] 3.6 Escribir `eventos/1125813949-FORM_ONLOAD.js` (hoy `//`) para ocultar `btnGenerarCodigo` al abrir
      (`$("#btnGenerarCodigo").hide();`). Releer en frío.
- [x] 3.7 `crear_evento_control` en `txtBuscarSolicitud`: ClickBuscar (3000) -> `buscarSolicitudCupon();`,
      ClickLimpiar (3005) -> vaciar el campo y `limpiarResultadoSolicitud();`, keyup (14) -> Enter llama a
      `buscarSolicitudCupon()`, cualquier otra tecla a `limpiarResultadoSolicitud()`; click (2) de
      `btnGenerarCodigo` -> `generarCodigoCupon();` (tipos confirmados en `relaciones_controles` de
      `skills/esquema-eventos.json` para 34 y 25) (verificar: los eventos figuran en `form.json`)
- [x] 3.8 `compilar_y_previsualizar` (esperar `exitoso: true`). Con lectura en frío, buscar en `form.json`
      los ID nuevos (tipo, `RESPONSIVE`, padre, orden, eventos), y en `form.html` que el INPUT SEARCH y los
      STATIC sean `<input>` con su etiqueta y el botón `<button>`, sin estilos en línea

## 4. Verificación funcional

- [x] 4.1 Testing automatizado (Playwright): el formulario está en `playwright/formularios.json`
      (`linksCuponesPagoZunda`) y lo cubre el smoke genérico. Correr
      `npm test -- -g "linksCuponesPagoZunda"` y verificar que pasa (sin spec nuevo: el flujo de
      generación modifica datos y no corresponde al smoke).
- [x] 4.2 Testing con Claude in Chrome sobre la instancia de DESARROLLO:
      - número vacío -> aviso;
      - número inexistente -> `MENSAJE_ERROR`;
      - configuración con código -> "ya tiene código" y botón deshabilitado;
      - configuración sin código -> titular y botón habilitado; editar el número -> botón
        deshabilitado y resultado limpio;
      - buscar de nuevo y generar -> mensaje de éxito, estado "ya tiene código" y UUID de 36
        caracteres en la base.

      Antes de generar, el desarrollador elige la configuración de prueba (se cambia un dato de
      DESARROLLO). Se anota acá cuál se usó.

      Resultado (2026-12-03, telemedicina.jakemate.net:15200, configuración 635252 MARQUEZ RODRIGO,
      elegida por el desarrollador):
      - vacío -> "Ingrese el número de solicitud.";
      - 999999999 -> "No existe la solicitud 999999999.";
      - 635252 -> "sin código" y botón habilitado; borrar un dígito -> botón deshabilitado,
        resultado vacío y `codSolicitudBuscada` nulo;
      - buscar de nuevo y generar -> mensaje de éxito, estado "ya tiene código" y botón
        deshabilitado;
      - en la base, `CODIGO_VALIDACION` = '4D8D2019-32CC-47C0-BFBD-F0980422587A' (36 caracteres);
      - `PROC_GEN_COD_VALID_CUPON_ZUNDA(635252)` posterior -> `RESULTADO` 0, "La solicitud 635252
        ya tiene código generado.", sin cambios.

      Único error de consola: `google is not defined` en `cMapJKMT.js`, de la plataforma y ajeno al
      change. 635252 queda con código en DESARROLLO.

      Esa prueba se hizo con la primera versión (INPUT INT + HTMLBOX, botón deshabilitado). Con la
      versión final (PANEL, INPUT SEARCH, STATIC, botón oculto), mismo día:
      - 635252 por Enter -> "Generado (el link está en el listado)" y botón oculto;
      - 635202 (CAMELO CUESTA NURIA CRISTINA) por Enter -> titular, "Sin generar" y botón visible;
        no se generó código.
      El vaciado del panel tras una generación exitosa no se probó en el navegador: requiere generar
      sobre otra configuración de DESARROLLO, con el ok del desarrollador.
- [x] 4.3 Verificación manual (desarrollador, con captura): la sección nueva se ve arriba del listado
      existente, bien alineada, y el listado (`btnBuscar` / `GRID_CUPONES`) sigue funcionando igual.
      (2026-12-03: el desarrollador dio el ok y pidió archivar. Se le pasaron 635155 y 635154 para
      probar la generación con el vaciado del panel.)

## Workflow follow-up

- Archivar con jkmate-archive (sync de specs, mensaje de cierre en tarea #7111 y ticket #75613,
  migración de los dos SP).
- Pase a Zunda: los dos SP, los dos webservices y el formulario, en paquete (con sus dependencias).
