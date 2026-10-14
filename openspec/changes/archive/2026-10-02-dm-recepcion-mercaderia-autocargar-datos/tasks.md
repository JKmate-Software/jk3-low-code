## 1. Verificación previa

- [x] 1.1 Leer `JK3-ADA/Forms/1002011643-recepcion_mercaderia/AGENTS.md` y confirmar en la vista
  previa (`abrir_vista_previa_formulario`, con un usuario que tenga un solo tipo de comprobante y
  un solo talonario) que `tipo_comp.selectItem()` dispara `TIPO_COMP_ONSELECTITEM`, es decir, que
  el talonario hoy se autocompleta al abrir. Si no lo dispara, frenar y revisar el design con el
  desarrollador antes de seguir.
  Verificado (2026-10-01) con script Playwright de solo lectura contra DESARROLLO: `JKSelectInstances["tipo_comp"].selectItem(...)` dispara `TIPO_COMP_ONSELECTITEM` (se observa el POST a `getTalonarioXTipoCbte`).

## 2. Corrección del filtro del talonario

- [x] 2.1 En `eventos/1002011643-FORM_ONLOAD.js`, reemplazar `$("#tipoCbte").val()` por
  `$("#tipo_comp").val()` en `JKSelectInstances["talonario"].filtros`. Se verifica con un `grep`
  sin ocurrencias de `tipoCbte` en el archivo.
- [x] 2.2 En `eventos/1002011643-100202443-TIPO_COMP_ONSELECTITEM.js`, mismo reemplazo en los
  filtros previos a `getTalonarioXTipoCbte`. Se verifica con un `grep` sin ocurrencias de
  `tipoCbte` en `eventos/`.
  `grep tipoCbte eventos/` sin resultados.

## 3. Carga automática inicial

- [x] 3.1 En `eventos/1002011643-FORM_SCRIPTS.js`, declarar `var autoCargaInicialPendiente = true;`
  y la función `intentarAutoCargaInicial()`: si `#perfil`, `#tipo_comp` y `#talonario` tienen
  valor, llama a `CargarDatosGenerales()`. Se verifica revisando el archivo: sin variables
  implícitas, `var` y camelCase.
- [x] 3.2 En `CargarPerfilxUsuario()` (mismo archivo), poner `autoCargaInicialPendiente = false`
  cuando `getTipoComprXPerfilEmpresa` devuelve una cantidad de filas distinta de 1 y en su callback
  de error. Se verifica leyendo ambas ramas.
- [x] 3.3 En `TIPO_COMP_ONSELECTITEM`, al inicio, capturar el flag en una variable local y apagar
  el global. En el callback de `getTalonarioXTipoCbte`, rama `resul.length == 1` y después del
  `selectItem`, llamar a `intentarAutoCargaInicial()` solo si la variable local es `true`. Se
  verifica leyendo el evento: el flag se consume antes de cualquier `return` temprano.
  Sintaxis validada con `node -e "new Function(src)"` en los 3 eventos.

## 4. Compilación

- [x] 4.1 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y releer de nuevo
  `form.json` para confirmar que no hubo cambios estructurales (mismos controles y eventos).
  `exitoso: true`; `form.json` releído: 42 controles / 26 eventos, sin cambios estructurales.

## 5. Testing automatizado (Playwright)

- [x] 5.1 `recepcion_mercaderia` ya está en `playwright/formularios.json` (sin exclusión). El ritual
  smoke genérico lo cubre y no hay spec nuevo que escribir. Correr
  `npm test -- -g "recepcion_mercaderia"` y confirmar que pasa.
  Corrido como `npm test -- _smoke.spec.js -g "recepcion_mercaderia" --project=DESARROLLO` (1 passed). Sin `_smoke.spec.js`, la corrida falla al cargar un spec ajeno (`visualizacion_datos_contratos_ss2.spec.js`: `loadConfig is not a function`).

## 6. Testing con Claude in Chrome

- [x] 6.1 Antes de cerrar, ejercitar contra DESARROLLO los escenarios de
  `specs/recepcion_mercaderia/carga-inicial-combos/spec.md`: apertura con 1/1/1, que debe cargar
  la grilla sola; cambio manual de `tipo_comp` posterior, que no debe recargar; y búsqueda manual
  del talonario filtrada por `tipo_comp`. Registrar lo observado.
  En lugar de Claude in Chrome se usó un script Playwright contra DESARROLLO (usuario 370, perfil 2 GENERAL, empresa 23, con los WS de `CargarDatosGenerales()` interceptados y abortados para no escribir). Resultados: (a) datos reales con 7 tipos de comprobante: sin autocarga y flag en false; la selección manual de tipo autoselecciona el talonario y no carga. (b) respuesta de `getTipoComprXPerfilEmpresa` recortada a 1 fila: autoselección de tipo y talonario y **un solo** intento de `getDetComprobantesPendientesCircuitoCompra`, aunque el tipo se autoselecciona dos veces (`CargarPerfilxUsuario` + `PERFIL_ONSELECTITEM`); la selección manual posterior no recarga. (c) filtros del talonario con `COD_TIPO_COMPROBANTE` = valor de `tipo_comp`.

## 7. Verificación manual

- [x] 7.1 Con un usuario que tenga varios tipos de comprobante o talonarios, confirmar que al abrir
  no hay carga automática y que `BTN_CARGAR_DATOS` carga como siempre. Depende de datos de
  configuración que el agente puede no tener, así que requiere confirmación del desarrollador
  (captura o descripción de lo visto).
  Confirmado por el desarrollador (2026-10-02): verificado en el formulario real, sin descripción adicional.
