## 1. Preparación y dependencias

- [x] 1.1 ~~Tomar el formulario 100384993 con `tomar_formulario_inspeccion`~~ — N/A (confirmado por el desarrollador 2026-10-05): esa tool pone el formulario en modo inspección de solo lectura y bloquea las tools de escritura; el formulario ya está tomado en `JK3-ADA/Forms/`
- [x] 1.2 Revisar los parámetros del reporte `crAsientosContablesModulos` (`obtener_json_reporte` / `listar_webservices_del_reporte`) y anotar el nombre real del parámetro equivalente a `PCOD_ASIENTO`; verificado cuando el nombre queda confirmado contra el JSON del reporte
- [x] 1.3 Linkear el reporte `crAsientosContablesModulos` con `linkear_reporte_formulario` y verificar que aparezca en `listar_reportes_del_formulario`
- [x] 1.4 Mostrar al desarrollador la tabla de la dependencia faltante `Insertar_Indexar_Mes` (usado en `CONTROL_FORM_10038878_CLICK`, no linkeado) y, solo con su confirmación explícita, linkearlo con `linkear_webservice_formulario`; verificar con `listar_webservices_del_formulario`

## 2. Controles nuevos

- [x] 2.1 Crear con `crear_control` el hidden (tipo 4) `COD_ASIENTO_GENERADO` y verificar su ID en `form.json` tras compilar
- [x] 2.2 Crear con `crear_control` el botón IMPRIMIR (tipo 25, `RESPONSIVE` `col-md-3`) junto a GENERAR (`mover_control` si hace falta) y anotar su ID de control (ID `btnImprimir`, control 1117412340)
- [x] 2.3 Crear con `crear_control` el modal (tipo 33) `MODALASIENTO` y, dentro, el htmlbox (tipo 29) `Contenedor_Pagina` (`col-md-12`); verificar la jerarquía padre/hijo en `form.json`

## 3. Eventos

- [x] 3.1 Crear con `crear_evento_formulario` el evento `SCRIPT` con `generarAsientoAjuste()`, `abrirAsientoGenerado(codAsiento)`, `imprimirAsientoGenerado()`, `limpiarAsientoGenerado()` y la deshabilitación inicial de IMPRIMIR (según design.md, decisiones 1, 4–7; `let`, jQuery, `BSAlert`, sin `alert()`)
- [x] 3.2 Editar `eventos/100384993-10038878-CONTROL_FORM_10038878_CLICK.js`: comentar el código actual con fecha y código de desarrollador y dejar solo la llamada a `generarAsientoAjuste()`; verificar que el archivo no contenga `alert(`
- [x] 3.3 Crear con `crear_evento_control` el click del botón IMPRIMIR que llame `imprimirAsientoGenerado()`
- [x] 3.4 Crear con `crear_evento_control` los eventos de cambio de `ddlEmp`, `ddlEje` y `txtFecDes` que llamen `limpiarAsientoGenerado()` (`ddlEmp`/`ddlEje` son SELECT AJAX tipo 17, que no admiten `change`: se usó `onSelectItem`; `txtFecDes` usa `change`)

## 4. Compilación y verificación

- [x] 4.1 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y releer en fresco `form.json`/`form.html` buscando los IDs `COD_ASIENTO_GENERADO`, `MODALASIENTO`, `Contenedor_Pagina` y el botón IMPRIMIR
- [x] 4.2 ~~Liberar el formulario con `liberar_inspeccion_formulario`~~ — N/A (ver 1.1)

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): `correcion_monetaria` ya está en `playwright/formularios.json`, lo cubre el smoke genérico; correr `npm test -- -g "correcion_monetaria"` y verificar que pase (2026-10-05: 1 passed en DESARROLLO, corrido como `npm test -- specs/_smoke.spec.js -g "correcion_monetaria" --project=DESARROLLO` porque `specs/visualizacion_datos_contratos_ss2.spec.js` rompe la colección con `loadConfig is not a function`, ajeno a este change)
- [x] 5.2 Testing con Claude in Chrome en la instancia DESARROLLO: GENERAR con campos vacíos (BSAlert), GENERAR con ejercicio/fecha que haga devolver `ERROR` (BSAlert, sin modal, IMPRIMIR deshabilitado), GENERAR exitoso (mensaje "Se generó el asiento de ajuste.", modal con `ingreso_asientos` del `COD_ASIENTO`, IMPRIMIR habilitado), IMPRIMIR (reporte solo con ese asiento) y cambio de `ddlEmp`/`ddlEje`/`txtFecDes` (IMPRIMIR deshabilitado) (2026-10-05: probado en vivo por el desarrollador, no con Claude in Chrome. OK: campos vacíos, ERROR del SP ("NO EXISTEN CUENTAS A AJUSTAR" / "LA FECHA NO ESTA DENTRO DEL EJERCICIO ACTIVO"), GENERAR exitoso con modal (asiento 96649) e IMPRIMIR. La limpieza al cambiar `ddlEmp`/`ddlEje`/`txtFecDes` queda verificada solo por código (eventos `onSelectItem`/`change` → `limpiarAsientoGenerado()`): no quedaron meses con índices en DESARROLLO para habilitar IMPRIMIR de nuevo)
- [x] 5.3 Verificación manual: el desarrollador confirma (preferentemente con captura) que el iframe del modal se ve con alto completo y que el PDF/preview del reporte muestra solo el asiento generado (2026-10-05: confirmado por el desarrollador con capturas del modal -- asiento COD_ASIENTO 96649 / CODIGO 124252 -- y del preview de `crAsientosContablesModulos` mostrando solo ese asiento)
