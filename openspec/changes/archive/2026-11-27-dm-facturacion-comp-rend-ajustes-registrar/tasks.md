## 1. Preparación

- [x] 1.1 Leer `JK3-ADA/Forms/100385157-facturacion_comprobantes_rend/AGENTS.md` y confirmar que el formulario está tomado en esta instancia, para que la escritura de `eventos/*.js` llegue a la BD. Verificación: un cambio de prueba en un `.js` se refleja al releerlo en frío.
- [x] 1.2 Guardar una copia de los 4 eventos que se editan (`FORM_ONLOAD.js`, `FORM_SCRIPTS.js`, `100383290-…_CLICK.js`, `100383292-…_CLICK.js`) en el scratchpad, para comparar en frío después de cada escritura. Verificación: las copias existen y tienen el mismo tamaño que los originales.

## 2. Funciones compartidas (`eventos/100385157-FORM_SCRIPTS.js`)

- [x] 2.1 Agregar `aplicarVisibilidadComprobante(idCheck, idTipCom, idTal)`: hace `.closest(".form-group").toggle(tildado)` sobre los dos combos, sin limpiar su valor (design, Decisión 2). Verificación: el archivo, releído, contiene la función y conserva intactas `buscarCuota` y `buscarCredito`.
- [x] 2.2 Ajustar `buscarCuota()`:
  - sin validaciones de check, tipo de comprobante ni talonario;
  - `PCOD_TALONARIO` se envía solo con `IN_CHECK_CUO_PER` tildado y `ddlTalCuo` con valor; si no, `undefined`;
  - en el callback de error, reemplazar `alert` por `BSAlert`.

  También `buscarCredito()` rehabilita el Registrar de Créditos (`CONTROL_FORM_100383290`), igual que ya hace `buscarCuota()` con el de Cuotas.

  Verificación: spec "Buscar en Cuotas Periódicas sin tipo de comprobante ni talonario obligatorios"; la versión vigente de `FORM_SCRIPTS` en la BD contiene `talonarioBusqueda`.
- [x] 2.3 Agregar `registrarCredito()` con la lógica que hoy está en `CONTROL_FORM_100383290_CLICK.js`:
  - validaciones: resultados, al menos una fila seleccionada, `IN_CHECK` tildado, `ddlTipComCre` + `ddlTalCre`, fecha válida;
  - se quita la validación de `ddlUsuCre`;
  - `#spinner` + `setTimeout(…, 0)` y el botón deshabilitado mientras procesa;
  - `Insertar_Sel_Semi_Rend_Cre` sincrónico, como hoy;
  - `Get_Fac_Comp_Rend_Cred` con `COD_USUARIO: _cod_usuario` y `FECHA` en `YYYY-MM-DD`;
  - resultado tolerante a respuesta vacía (design, Decisiones 3 a 6).

  Verificación: spec "Usuario Imputa solo filtra", "Validaciones de Registrar", "Indicador de proceso", "Resultado de Registrar" (Créditos).
- [x] 2.4 Agregar `registrarCuota()` con la lógica que hoy está en `CONTROL_FORM_100383292_CLICK.js`:
  - mismas validaciones, ahora sobre `IN_CHECK_CUO_PER`, `ddlTipComCuo` y `ddlTalCuo`;
  - spinner y botón como en 2.3;
  - `COD_USUARIO: _cod_usuario`;
  - éxito = `MENSAJE_ERROR` vacío: limpiar la grilla y el filtro;
  - error: mostrar el mensaje y recargar con `PROC_GET_COMP_REND_CUO_PER`;
  - sin `return fasle`.

  Verificación: spec "Resultado de Registrar" (Cuotas).
- [x] 2.5 Agregar `finalizarRegistro(...)`: oculta `#spinner`, rehabilita el botón y, si hubo éxito, hace `FuncionesGrillas.llenarGrilla(<grilla>, [])` y vacía `FILTRO_*`. Verificación: `registrarCredito` y `registrarCuota` la llaman en todas las salidas de éxito y de error, incluidos los callbacks de error de los webservices.

## 3. Eventos existentes

- [x] 3.1 `eventos/100385157-100383290-CONTROL_FORM_100383290_CLICK.js`: dejar comentado el código anterior (`// 2026-11-26 DM: movido a registrarCredito()`) y llamar a `registrarCredito();`. Verificación: releer en frío; queda una sola línea activa y el resto comentado.
- [x] 3.2 `eventos/100385157-100383292-CONTROL_FORM_100383292_CLICK.js`: lo mismo con `registrarCuota();`, conservando el bloque que ya estaba comentado. Verificación: releer en frío; no queda `fasle` en código activo.
- [x] 3.3 `eventos/100385157-FORM_ONLOAD.js`: agregar `txtFecCre` y `txtFecCuo` con `moment().format("DD/MM/YYYY")` y las llamadas a `aplicarVisibilidadComprobante` para `IN_CHECK` y `IN_CHECK_CUO_PER`, sin tocar las 4 líneas existentes de grillas. Verificación: releer en frío y comparar contra la copia de 1.2.

## 4. Eventos nuevos

- [x] 4.1 `crear_evento_control` tipo `change` (17, confirmado en `relaciones_controles` para `COD_TIPO_CONTROL` 2) sobre `IN_CHECK` (111251153), con `aplicarVisibilidadComprobante("IN_CHECK", "ddlTipComCre", "ddlTalCre");`. Verificación: aparece `eventos/100385157-111251153-*_CHANGE.js` con ese código.
- [x] 4.2 `crear_evento_control` tipo `change` sobre `IN_CHECK_CUO_PER` (111251156), con `aplicarVisibilidadComprobante("IN_CHECK_CUO_PER", "ddlTipComCuo", "ddlTalCuo");`. Verificación: aparece `eventos/100385157-111251156-*_CHANGE.js`.

## 5. Compilación

- [x] 5.1 `compilar_y_previsualizar` y esperar `exitoso: true`. Después, releer en frío `eventos/eventos.json` y los 6 `.js` tocados: los IDs 111251153 y 111251156 tienen su `change`, y el código de cada `.js` coincide con lo escrito.

## 6. Testing

- [x] 6.1 **Testing automatizado (Playwright)**: el formulario ya está en `playwright/formularios.json` (`facturacion_comprobantes_rend`), así que lo cubre el smoke genérico y no hay spec nuevo. Correr `npm test -- -g "facturacion_comprobantes_rend"` con el toolchain de `playwright/README.md`. Verificación: verde. Es solo humo: no prueba el circuito.
  - 2026-11-27: verde en DESARROLLO (1 passed, exit 0), con `npm install` y `npx playwright install chromium` en la carpeta real del repo. La primera corrida dio exit 78 (entorno inalcanzable en el preflight); al reintentar respondió.
- [x] 6.2 **Anulada (2026-11-27, a pedido del desarrollador)**. ~~Testing con Claude in Chrome (si está disponible), sobre DESARROLLO:~~
  - al abrir, las fechas están en el día y los 4 combos ocultos;
  - tildar y destildar cada check muestra y oculta solo los combos de su solapa;
  - Buscar en Cuotas no exige check, tipo de comprobante ni talonario; `PCOD_TALONARIO` viaja solo con el check tildado y talonario elegido;
  - Registrar sin fila seleccionada o con el check destildado avisa sin llamar a webservices;
  - en la consola no hay errores de JS.
- [x] 6.3 **Verificación manual** (desarrollador, con captura), porque genera comprobantes reales en DESARROLLO:
  - Registrar en Créditos y en Cuotas con una fila: el spinner se ve durante el proceso y la grilla queda vacía al terminar;
  - el comprobante generado queda con `COMPROBANTES.COD_USUARIO` = usuario logueado, aunque se haya buscado con otro en Usuario Imputa;
  - en Créditos, `FECHA` del comprobante = fecha elegida (probar con un día ≤ 12 para descartar la inversión día/mes).
