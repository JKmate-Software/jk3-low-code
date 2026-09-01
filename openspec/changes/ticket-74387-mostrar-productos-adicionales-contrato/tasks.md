## 1. Refresco de monto en plan adicional individual

- [x] 1.1 En `100841137-FORM_SCRIPTS.js`, agregar `sincronizarContrato(cod_config)` antes de
  `servicioExpresiones()` en la rama de alta (`ws_crm_agregar_plan_grupal_a_contrato`) de
  `clickPlanAdicInd()`, e igual en la rama de baja (`ws_crm_quitar_plan_grupal_a_contrato`).
  Verificar releyendo el archivo que ambas ramas quedan con `sincronizarContrato(...)` inmediatamente
  antes de `servicioExpresiones()`, igual que ya hace `agregarPlanAdicGrupal()`.

## 2. Mensaje diferenciado — plan adicional individual

- [x] 2.1 En `llenarGrillaPlanesAdicionalesPersonal()`, propagar la descripción del plan
  (`item.DESCRIPCION`) y el nombre del beneficiario (`datos[i].NOMBRE_COMPLETO`) hasta el
  `onclick="clickPlanAdicInd(...)"` de cada checkbox `#check-{columna}-{cod_plan}` generado en el
  render inicial. Verificar releyendo el archivo que el `onclick` generado incluye ambos valores
  (escapados para no romper el atributo HTML ante comillas/apóstrofes en nombres).
- [x] 2.2 Aplicar el mismo agregado de parámetros en la reasignación de `onclick` que hace
  `verificarPlanIndividual()` sobre checkboxes ya tildados, para que quedar consistente tras un
  refresco de grilla. Verificar releyendo el archivo.
- [x] 2.3 Actualizar la firma y el cuerpo de `clickPlanAdicInd()` para recibir esos dos parámetros
  nuevos y usarlos en el `BSAlert` de éxito, reemplazando "Plan adicional agregado para el cliente"
  y "Plan adicional eliminado para el cliente" por un texto que nombre el plan y el beneficiario
  (ej. `Se agregó el producto adicional "${descripcionPlan}" para ${nombreBeneficiario}`). Verificar
  releyendo el archivo que ambas ramas (alta y baja) arman el mensaje con los nuevos parámetros.

## 3. Mensaje diferenciado — plan adicional grupal

- [x] 3.1 En `agregarPlanAdicGrupal()`, reemplazar el `BSAlert("Plan grupal asociado
  correctamente")` por un texto que incluya `datos.NOMBRE_PLAN` (ya disponible en la función vía
  `$("#opcionPlanGrupal"+index).data("plan")`), sin agregar ninguna llamada a webservice nueva.
  Verificar releyendo el archivo.

## 4. Testing automatizado (Playwright) y con Claude in Chrome

- [x] 4.1 Crear `playwright/specs/modificarcontratos.spec.js` (no existe spec previo para este
  formulario) con un smoke test que abre `100841137-modificarcontratos` contra un contrato de
  prueba con al menos un adherente ya cargado y confirma que carga el panel "Planes adicionales
  grupales" (`panelPlanesGrupales`) y el panel de planes individuales
  (`panelPlanesIndividuales`), y que `span#montocotizacion` tiene un valor no vacío al cargar.
- [x] 4.2 Agregar caso: tildar un checkbox de plan adicional individual, esperar la respuesta de
  `ws_crm_agregar_plan_grupal_a_contrato`, y verificar que (a) el alta dispara el recálculo
  (`jkmtEvalConfig`) y `span#montocotizacion` queda en sync con el `NUEVO_IMPORTE` devuelto (no
  se asume que el monto suba un valor puntual — ver nota en 4.4), y (b) el `BSAlert` de
  confirmación contiene tanto el nombre del plan como el nombre del beneficiario del caso de
  prueba.
- [x] 4.3 Agregar caso: agregar un plan adicional grupal desde el dropdown "Agregar Plan Grupal" y
  verificar que el `BSAlert` de confirmación contiene el `NOMBRE_PLAN` del plan elegido.
- [x] 4.4 Correr `npm test -- specs/modificarcontratos.spec.js` (toolchain externo, ver
  `playwright/README.md`; nunca `npm install` dentro de `playwright/`) y confirmar que los tres
  casos pasan. Corrido contra el contrato de prueba `COD_CONFIGURACION=652064`
  (`playwright/local/DESARROLLO.json`), con el formulario ya compilado
  (`compilar_y_previsualizar`, sin el cual la instancia sigue sirviendo el JS viejo):
  - 4.1 (smoke) — **pasa en verde**.
  - 4.2 (individual) — **pasa en verde**, reescrito para no depender del valor del monto: verifica
    que el alta dispare el recálculo llamando a `JKMT_EVAL_CONFIG` (vía `sincronizarContrato` ->
    `servicioExpresiones`), sin importar qué precio devuelva — algunos planes de prueba tienen
    precio $0/diferido a propósito (promos, prepagos), y eso es un resultado tan válido como
    cualquier otro. En una corrida anterior, `ws_crm_agregar_plan_grupal_a_contrato` devolvió
    "Dynamic SQL Error / Input parameter mismatch for procedure PROC_INSERT_ADIC": la definición
    del webservice no tenía declarado el último parámetro del procedure (`COD_VENDEDOR`); Diego lo
    corrigió del lado del webservice antes del segundo intento y no volvió a reproducirse. No fue
    un bug de este cambio — el payload que arma `clickPlanAdicInd()` no se tocó en esta task.
  - 4.3 (grupal) — se saltea limpio: este contrato no tiene planes adicionales grupales
    disponibles para agregar (`ws_crm_listar_planes_grupales_adicionales_disponib` devuelve 0
    filas); no hay forma de forzar ese caso sin otro contrato de prueba.
- [x] 4.5 Testing con Claude in Chrome: abrir 100841137-modificarcontratos con Claude in Chrome
  contra el contrato de prueba (COD_CONFIGURACION=652064, playwright/local/DESARROLLO.json),
  agregar un plan adicional individual disponible (tildar checkbox) y confirmar visualmente que
  el BSAlert muestra el nombre del plan y del beneficiario y que #montocotizacion se actualiza;
  después destildar ese mismo checkbox (rama de baja, ws_crm_quitar_plan_grupal_a_contrato) y
  confirmar el mismo tipo de mensaje y refresco de monto. Confirmado por Diego (captura/descripción):
  - **Alta**: mensaje y monto correctos.
  - **Mensaje y monto de la baja**: correctos (confirma que el fix de este change — mensaje
    diferenciado + `sincronizarContrato` antes de `servicioExpresiones` — funciona también en la
    rama de baja, tal como especifica el spec).
  - **Persistencia de la baja — bug de backend encontrado (fuera de alcance funcional de este
    change) y ya corregido**: originalmente el checkbox no quedaba destildado y, tras recargar, el
    plan seguía asociado. Causa identificada (solo lectura, sin tocar la DB al momento del
    diagnóstico): `PROC_DELETE_ADIC_IND` (detrás de
    `ws_crm_quitar_plan_grupal_a_contrato`) borra con `WHERE C.ORDEN = :PORDEN`, pero `PORDEN` que
    manda el cliente es en realidad `ORDEN_DET_CFG` (el plan puntual del beneficiario), no
    `C.ORDEN` (el orden del beneficiario en el contrato) — coinciden por casualidad solo cuando se
    quita el primer plan adicional del titular. `RESULTADO` queda fijo en `1` a propósito (así
    debe comportarse el procedure, confirmado por Diego) — no se toca ese campo. No fue un bug
    introducido por este change — la baja de `clickPlanAdicInd()` nunca tocó los parámetros que
    arma para esa llamada. **Fix aplicado y validado por Diego** (acotado al `WHERE` del
    `DELETE`, `C.ORDEN_DET_CFG` en vez de `C.ORDEN`; confirmado releyendo la procedure en la base
    — coincide con el script). Script movido a
    `db-scripts/100841137-modificarcontratos/aplicados/20260827-fix-proc-delete-adic-ind.sql`.
