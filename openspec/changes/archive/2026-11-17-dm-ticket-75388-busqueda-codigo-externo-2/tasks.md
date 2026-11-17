## 1. Base de datos (DESARROLLO, con confirmación en `jkmate-apply`)

- [x] 1.1 Índice condicional sobre `CONFIG_CUOTAS_PERIODICAS.CODIGO`:
  `db-scripts/ConsultaMostradorServiciosSociales/pendientes/IDX_CONFIG_CUOTAS_PERIODICASCOD.sql`.
  Verificar con `SELECT` sobre `RDB$INDEX_SEGMENTS` que haya un índice con `CODIGO` como primer
  segmento.
- [x] 1.2 SP `PROC_LIST_CONFIG_X_COD_EXTERNO`:
  `db-scripts/ConsultaMostradorServiciosSociales/pendientes/PROC_LIST_CONFIG_X_COD_EXTERNO.sql`.
  Verificar con `SELECT * FROM PROC_LIST_CONFIG_X_COD_EXTERNO(...)` en DESARROLLO:
  - con un `CODIGO` real devuelve `RESULTADO = 1`;
  - con `'N/A'` y con `'0000'` devuelve `RESULTADO = 0` y "Código no válido para búsqueda";
  - con un código inexistente devuelve "No se encontraron contratos con ese código";
  - con `P_SOLO_ACTIVO = 1`, un contrato con `FECHA_BAJA` no aparece.
- [x] 1.3 SP `PROC_GET_CODIGOS_EXT_CONFIG`:
  `db-scripts/ConsultaMostradorServiciosSociales/pendientes/PROC_GET_CODIGOS_EXT_CONFIG.sql`.
  Verificar que con un `COD_CONFIGURACION` real devuelve sus dos códigos sin espacios finales y
  `RESULTADO = 1`.

## 2. Webservices y browser

- [x] 2.1 `crear_webservice_desde_procedure` con `PROC_LIST_CONFIG_X_COD_EXTERNO`, linkeado al
  formulario 1000010134. Verificar con `consultar_parametros_webservice` que los parámetros sean
  `P_CODIGO` y `P_SOLO_ACTIVO`.
- [x] 2.2 `crear_webservice_desde_procedure` con `PROC_GET_CODIGOS_EXT_CONFIG`, linkeado al
  formulario. Verificar que el parámetro sea `P_COD_CONFIGURACION`.
- [x] 2.3 `crear_browser` `BROW_PROC_LIST_CONFIG_X_COD_EXTERNO` sobre
  `PROC_LIST_CONFIG_X_COD_EXTERNO`:
  - parámetros de entrada `P_CODIGO` y `P_SOLO_ACTIVO`;
  - columnas visibles Cód. Externo 2 (`CODIGO_EXTERNO_2`), Código (`CODIGO`), Solicitud
    (`COD_CONFIGURACION`), Titular (`NOMBRE`), Nro. Doc. (`NRO_DOCUMENTO`) y Baja (`FECHA_BAJA`);
  - `RESULTADO`/`MENSAJE_ERROR` no se exponen: el SSQL filtra `WHERE RESULTADO = 1` y solo se
    declaran como columnas de salida las seis visibles (`FECHA_BAJA` formateada con `FORMATO_FECHA`).
  Después, `linkear_browser_formulario`. Verificar con `consultar_browser_por_nombre` y
  `listar_browsers_del_formulario`.
- [x] 2.4 Verificar que `dependencias/dependencias.json` del formulario liste los dos webservices y
  el browser nuevos.

## 3. Controles del formulario

- [x] 3.1 `modificar_control` de `SEARCH_COD_EXT` (111748328): `TITULO` "Código / Cód. Externo 2",
  `RESPONSIVE` `col-md-3`.
- [x] 3.2 `modificar_control` de `codigoExterno` (111748329): `RESPONSIVE` `col-md-6`.
- [x] 3.3 `crear_control` `codigoExterno2`:
  - tipo 6, título "Código Externo 2", `RESPONSIVE` `col-md-6`;
  - padre `CONTROL_FORM_1000148` (1000148).
  Después, reordenar con `modificar_control` + `ORDEN`: `codigoExterno2` = 21, `txtFechaRenovado` = 22,
  `txtFechaUltimaRenovacion` = 23, `txtFechaProximaRenovacion` = 24. Se usa `ORDEN` y no `mover_control`
  porque `skills/move_control.md` del formulario lo indica para reordenar dentro del mismo contenedor.
- [x] 3.4 `compilar_y_previsualizar` (`exitoso: true`). Después, relectura fresca de `form.json` y
  `form.html` buscando `SEARCH_COD_EXT`, `codigoExterno` y `codigoExterno2`:
  - títulos y `RESPONSIVE` correctos;
  - `codigoExterno2` con `readonly` y orden 21, después de `codigoExterno`.

## 4. Eventos JS

- [x] 4.1 En `eventos/1000010134-FORM_SCRIPTS.js`, agregar la función `buscarPorCodigoExterno()`:
  - lee `$("#SEARCH_COD_EXT").val()` y `chkActivo`;
  - llama con `WebserviceJKMT.Ejecutar` a `PROC_LIST_CONFIG_X_COD_EXTERNO`;
  - si la respuesta está vacía o `RESULTADO == 0`, muestra `BSAlert(MENSAJE_ERROR)`;
  - con 1 fila, llama a `BuscaDatos({COD_CONFIGURACION_ING})`;
  - con más de una, llama a `BrowsersJKMT.Iniciar('BROW_PROC_LIST_CONFIG_X_COD_EXTERNO', ...)` y, al
    elegir, a `BuscaDatos`.
  Escribir el archivo completo y releerlo en frío contra el original.
- [x] 4.2 Reescribir `eventos/1000010134-111748328-SEARCH_COD_EXT_CLICKBUSCAR.js` para que solo
  llame a `buscarPorCodigoExterno()`. Verificar que ya no envía `ENTRADA_CODIGO_EXTERNO`.
- [x] 4.3 En `llenarcampos(fila)`, reemplazar `$("#codigoExterno").val(fila.CODIGO)`:
  - llamar a `PROC_GET_CODIGOS_EXT_CONFIG` con `fila.COD_CONFIGURACION`;
  - cargar `codigoExterno` y `codigoExterno2` (vacíos si no hay valor o el array viene vacío).
  Releer en frío.
- [x] 4.4 En `limpiarcampos`, vaciar también `codigoExterno` y `codigoExterno2`.
  `SEARCH_COD_EXT_CLICKLIMPIAR` ya llama a `limpiarcampos()`, así que no hace falta tocarlo. Hoy `SEARCH_COD_EXT` ya se vacía en la línea 1090 de `FORM_SCRIPTS`. Releer en
  frío.
- [x] 4.5 `compilar_y_previsualizar` (`exitoso: true`), aunque solo cambiaron eventos existentes.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): `ConsultaMostradorServiciosSociales` ya está en
  `playwright/formularios.json`, así que el smoke genérico lo cubre. Correr
  `npm test -- -g "ConsultaMostradorServiciosSociales"` y verificar que pase.
- [x] 5.2 Testing con Claude in Chrome contra DESARROLLO (o el testing del cliente, si el desarrollador
  lo despliega):
  - código único → carga directa con los dos códigos visibles;
  - código repetido → ventana de selección y carga del elegido;
  - `N/A` → mensaje de código no válido;
  - contrato dado de baja con y sin "Sólo Activo";
  - carga por Cliente → `codigoExterno` y `codigoExterno2` llenos.
  Detallar lo ejercitado.
- [x] 5.3 Verificación manual (layout): en pantalla ancha, la fila del buscador queda `col-md-4` +
  `col-md-3` + `col-md-2` sin cortar el título, y "Código Externo" y "Código Externo 2" quedan lado a
  lado en la solapa Datos de Certificado. Requiere confirmación del desarrollador con captura.

## 6. Textos para México (pedido del cliente)

- [x] 6.1 `modificar_columna_salida_browser` en `BROW_PROC_LIST_CONFIG_X_COD_EXTERNO`:
  `CODIGO_EXTERNO_2` → "Contrato Planes", `CODIGO` → "Código ISSSTE". Verificar con
  `consultar_browser_por_nombre` que el resto de las columnas y su orden no cambien.
- [x] 6.2 En `eventos/1000010134-FORM_SCRIPTS.js`, después del bloque RFC (`PRJ_MEXICO`), agregar el
  bloque que cambia las etiquetas de `SEARCH_COD_EXT`, `codigoExterno` y `codigoExterno2` con
  `$("#<id>").closest(".form-group").find("label").first().text(...)`. Escribir el archivo completo y
  releerlo en frío contra el original.
- [x] 6.3 `compilar_y_previsualizar` (`exitoso: true`) y `node --check` del evento.
- [x] 6.4 Verificación manual del desarrollador:
  - en DESARROLLO (sin `PRJ_MEXICO`) siguen las etiquetas genéricas y el browser muestra los títulos
    nuevos;
  - en el testing de México, con captura, se ven los tres textos del cliente.
