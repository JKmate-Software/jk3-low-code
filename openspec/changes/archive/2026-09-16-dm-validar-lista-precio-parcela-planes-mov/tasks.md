## 1. Dependencia y verificación previa

- [x] 1.1 Confirmar con el desarrollador el linkeo de `PROC_GET_TIPOS_CONTRATO` como nueva
  dependencia del formulario `1002011580-planes_mov` (mostrar tabla: nombre, motivo — se invoca
  desde JS para resolver `CATEGORIA` del tipo de contrato elegido) y linkearlo recién con
  confirmación explícita. Verificación: `dependencias/dependencias.json` incluye
  `PROC_GET_TIPOS_CONTRATO` y existe su `.md` en `dependencias/webservices/`.
  **Hallazgo durante la implementación (confirmado con el desarrollador)**: el webservice
  `PROC_GET_TIPOS_CONTRATO` (`COD_METODO_WEBSERVICE 1008119`) ya existía, pero su SSQL solo
  traía `COD_TIPO_CONTRATO, NOMBRE` (sin `CATEGORIA`) y lo consumían otros 6 formularios
  (`abm/ReporteadorGestionCreditos`, `abm/contratos`, `abm/ingreso_contratos` ×2,
  `abm/tipo_servicio`, `abm/tiposdepropuestas` ×2, verificado con `JKMT_DONDE_SE_USA`). Se amplió
  su SSQL a `SELECT COD_TIPO_CONTRATO, NOMBRE, CATEGORIA FROM PROC_GET_TIPOS_CONTRATO` (cambio
  aditivo, riesgo BAJO) con `modificar_webservice` y luego se linkeó a `planes_mov` con
  `linkear_webservice_formulario`. Verificado: `consultar_webservice_por_codigo` confirma el SSQL
  nuevo, y `dependencias/dependencias.json` ya incluye `PROC_GET_TIPOS_CONTRATO` con su
  `dependencias/webservices/PROC_GET_TIPOS_CONTRATO.md`.

## 2. Lógica compartida en FORM_SCRIPTS

- [x] 2.1 Agregar en `eventos/1002011580-FORM_SCRIPTS.js` la variable de módulo que guarda si el
  tipo de contrato elegido es de categoría Parcela (junto a `tienePlanesVenta`/`tieneListaPrecios`
  existentes). Verificación: variable declarada, sin colisión de nombre con las existentes.
  Hecho: `var esParcelaContratoSeleccionado = false;` agregada junto a las otras dos.
- [x] 2.2 Agregar la función `actualizarCategoriaContratoSeleccionado(codTipoContrato)`: si
  `codTipoContrato` es vacío/nulo, resetea el estado a "no Parcela"; si no, invoca
  `WebserviceJKMT.Ejecutar('PROC_GET_TIPOS_CONTRATO', {}, ..., ..., false)` de forma síncrona,
  busca la fila con ese `COD_TIPO_CONTRATO` y actualiza el estado según su `CATEGORIA`.
  Verificación: llamar la función manualmente (o vía el evento de 3.1) con un
  `COD_TIPO_CONTRATO` de categoría Parcela conocido y confirmar que el estado queda en `true`, y
  con uno de categoría `'Básico'` que queda en `false`.
  Hecho: función agregada en `FORM_SCRIPTS.js` después de `verificarControlesCombos()`. Verificación
  funcional queda para 5.1-5.4 (manual, con el desarrollador) — depende de que el evento 3.1 y
  `FORM_ONLOADRECORD` (3.2) la llamen en runtime.
- [x] 2.3 Agregar la función `validarListaPrecioObligatoriaParcela()`: si el estado indica Parcela
  y `$("#select_lista").val()` está vacío, muestra `BSAlert(...)` con el mensaje de campo
  faltante y devuelve `false`; caso contrario devuelve `true`. Verificación: invocarla a mano en
  consola del navegador con ambos combos en distintas combinaciones (Parcela+vacío,
  Parcela+completo, no-Parcela+vacío) y confirmar el resultado esperado en cada caso.
  Hecho: función agregada. Verificación funcional queda para 5.1-5.4.

## 3. Eventos del formulario

- [x] 3.1 Crear el evento `ONSELECTITEM` sobre el control `select_contrato` con la tool MCP
  `crear_evento_control`, cuyo cuerpo llama a `actualizarCategoriaContratoSeleccionado(value)`.
  Verificación: tras `compilar_y_previsualizar` (exitoso: true), releer `form.json` en frío y
  confirmar que `select_contrato` tiene el evento `ONSELECTITEM` apuntando a la función nueva.
  Hecho: evento creado (`controlId 100201622`), verificado en `form.json`
  (`NOMBRE_FUNCION: select_contrato_ONSELECTITEM`) y en
  `eventos/1002011580-100201622-select_contrato_ONSELECTITEM.js`.
- [x] 3.2 Editar `eventos/1002011580-FORM_ONLOADRECORD.js` para llamar a
  `actualizarCategoriaContratoSeleccionado(row.coD_TIPO_CONTRATO)` cuando `row` existe (antes o
  después de `setearControles(row)`, sin alterar el resto del handler). Verificación: abrir un
  plan de movimiento existente con tipo de contrato de categoría Parcela sin volver a tocar
  `select_contrato`, y confirmar (log o breakpoint) que el estado queda en `true`.
  Hecho: llamada agregada después de `setearControles(row)`. Verificación funcional en 5.4
  (manual, con el desarrollador).
- [x] 3.3 Editar `eventos/1002011580-FORM_ONBEFOREINSERTRECORD.js` para llamar a
  `validarListaPrecioObligatoriaParcela()` después de `verificarControlesCombos()` y, si devuelve
  `false`, cancelar el guardado (`return false`) sin tocar el resto del archivo (bloques
  comentados existentes quedan igual). Verificación: intentar dar de alta un plan con tipo de
  contrato Parcela y lista de precios vacía — el alta se cancela y se ve el mensaje.
  Hecho: agregado al final del handler, antes del `return true` existente; bloques comentados
  intactos. Verificación funcional en 5.1 (manual, con el desarrollador).
- [x] 3.4 Editar `eventos/1002011580-FORM_ONBEFOREUPDATERECORD.js` con el mismo agregado que 3.3.
  Verificación: editar un plan existente de categoría Parcela, vaciar la lista de precios e
  intentar guardar — la edición se cancela y se ve el mensaje.
  Hecho: mismo agregado. Verificación funcional en 5.4.

## 4. Compilación y verificación en frío

- [x] 4.1 Ejecutar `compilar_y_previsualizar` sobre `1002011580-planes_mov` una sola vez al final
  de la tanda de cambios estructurales (evento nuevo de 3.1) y confirmar `exitoso: true`.
  Verificación: respuesta de la tool con `exitoso: true`/`compiladoExitosamente: true`.
  Hecho: `compiladoExitosamente: true`.
- [x] 4.2 Releer `form.json`/`form.html` en frío (buscar el `ID` de `select_contrato` y el evento
  nuevo puntualmente, sin listar el árbol completo) y confirmar que el evento aparece correcto.
  Verificación: fragmento de `form.json` mostrado con el evento `ONSELECTITEM` en
  `select_contrato`.
  Hecho: confirmado (ver 3.1).

## 5. Verificación manual

- [x] 5.1 Caso: alta con tipo de contrato Parcela y lista de precios vacía → debe bloquearse.
  En `abm/planes_mov`, alta nueva: elegir tipo de contrato COD_TIPO_CONTRATO=50 "LOTES FUTURO"
  (categoría Parcela) en select_contrato, dejar select_lista vacío, guardar.
  Verificación: aparece el mensaje de "falta completar lista de precios" y el alta no se guarda
  (confirmar con el desarrollador, captura si es posible).
  Confirmado por el desarrollador: pasa correctamente.

- [x] 5.2 Caso: alta con tipo de contrato Parcela y lista de precios completa → debe guardar OK.
  Mismo tipo de contrato (COD_TIPO_CONTRATO=50 "LOTES FUTURO"), completar select_lista con
  COD_LISTA_PRECIO=3 "SECTOR A", guardar.
  Verificación: el alta se guarda sin bloqueo (confirmar con el desarrollador).
  Confirmado por el desarrollador: pasa correctamente.

- [x] 5.3 Caso: tipo de contrato Básico con lista de precios vacía → debe guardar OK (alta y
  edición). Usar COD_TIPO_CONTRATO=4 "INNOMINADOS CLASICO" (categoría Básico) en select_contrato,
  dejar select_lista vacío, guardar (probar tanto en alta como editando un registro existente).
  Verificación: el guardado se completa sin ningún bloqueo relacionado a lista de precios
  (confirmar con el desarrollador).
  Confirmado por el desarrollador: pasa correctamente.

- [x] 5.4 Caso: edición de un plan existente Parcela sin volver a tocar el combo de tipo de
  contrato, con lista de precios vacía → debe bloquearse (cubre `FORM_ONLOADRECORD`).
  Abrir para editar el plan existente COD_PLAN_MOV=2 "SECTOR A" (ya tiene COD_TIPO_CONTRATO=50
  "LOTES FUTURO", categoría Parcela, y COD_LISTA_PRECIO=5 cargado). Sin tocar select_contrato,
  vaciar select_lista y guardar.
  Verificación: aparece el mensaje de "falta completar lista de precios" y la edición no se
  guarda (confirmar con el desarrollador). Importante: no guardar el plan vacío de verdad si el
  guardado llegara a NO bloquearse — revertir el registro (recargar sin guardar) para no dejar
  SECTOR A sin lista de precios en la base real.
  Confirmado por el desarrollador: pasa correctamente.
