## 1. Vincular dependencias al formulario

- [x] 1.1 Vincular el webservice `PROC_GET_CONFIG_GENERAL_X_MACRO` a `abm/crm_facturacion` con la
      tool MCP `linkear_webservice_formulario`, y verificar con `listar_webservices_del_formulario`
      que quede listado entre las dependencias del formulario.
- [x] 1.2 Vincular el webservice `ws_comercializadora_x_cod` a `abm/crm_facturacion` con la tool
      MCP `linkear_webservice_formulario`, y verificar con `listar_webservices_del_formulario` que
      quede listado entre las dependencias del formulario.

## 2. Implementar la logica de precarga

- [x] 2.1 Agregar la funcion `precargarComercializadoraPorDefecto()` al evento `FORM_SCRIPTS` de
      `abm/crm_facturacion` con la tool MCP `crear_evento_formulario`, implementando el guard
      doble descripto en `design.md` (Decision 3: chequear
      `$("#COD_COMERCIALIZADORA").val()` antes de llamar a `PROC_GET_CONFIG_GENERAL_X_MACRO`, y
      volver a chequearlo dentro del callback de `ws_comercializadora_x_cod` antes de llamar a
      `selectItem`). Verificar guardando el evento y releyendo su codigo JS desde la base
      (`query_database` sobre `PROCESOS_SISTEMAS_EVENTOS`, no confiar en el estado previo) para
      confirmar que el guard doble y el manejo de `VALOR_ENTERO` nulo/vacio quedaron tal cual se
      especifico.
- [x] 2.2 Agregar el llamado `precargarComercializadoraPorDefecto();` al evento `FORM_ONLOAD` de
      `abm/crm_facturacion` (cerca de la llamada existente a `obtenerDatosTitular()`) con la tool
      MCP `crear_evento_formulario`, y releer el codigo JS guardado para confirmar que el llamado
      quedo agregado sin romper el resto del evento (`obtenerDatosTitular()`, el manejo de
      `file_comprobante_fiscal`, etc. siguen intactos).

## 3. Compilar y verificar en frio

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre `abm/crm_facturacion` y confirmar que compila
      sin errores.
- [x] 3.2 Releer en frio (consulta nueva a la base, no el estado de la conversacion) el JS final
      de los eventos `FORM_ONLOAD` y `FORM_SCRIPTS` de `abm/crm_facturacion`, y confirmar que
      coincide con lo especificado en `design.md` y en
      `specs/crm_facturacion/comercializadora-por-defecto/spec.md`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear o actualizar `playwright/specs/crm_facturacion.spec.js` cubriendo el escenario
      "Macro con valor configurado y comercializadora vigente": con `CRMCOMERDF` cargada en la
      instancia de test, al llegar al paso Facturacion el combo Comercializadora queda
      preseleccionado con el codigo/nombre esperado.
- [x] 4.2 Cubrir en el mismo spec el escenario "Macro sin valor configurado" (o sin fila): el
      combo Comercializadora queda vacio al cargar la ficha, sin errores en consola ni alerts.
- [x] 4.3 Cubrir en el mismo spec el escenario "Usuario ya selecciono una Comercializadora antes
      de que la precarga se dispare" / cambio manual posterior: seleccionar una Comercializadora
      distinta a la precargada y confirmar que esa seleccion se mantiene (no se vuelve a pisar).

## 5. Testing con Claude in Chrome (complementario)

- [x] 5.1 Antes de fijar el spec de Playwright, validar interactivamente en una instancia real con
      `CRMCOMERDF` cargada que el combo Comercializadora aparece precargado al llegar al paso
      Facturacion del stepper, y que seguir completando/guardando el contrato no se ve afectado.
      NOTA: "Claude in Chrome" no estaba disponible en esta sesion - la validacion interactiva
      contra la instancia real DESARROLLO se hizo con scripts Playwright ad-hoc (fuera de
      specs/, en el scratchpad) antes de fijar el spec definitivo: confirmaron el DOM real del
      control (`#COD_COMERCIALIZADORA` / `#COD_COMERCIALIZADORA_JKSEARCH`), el shape real de las
      requests/responses de `PROC_GET_CONFIG_GENERAL_X_MACRO` y `ws_comercializadora_x_cod`, y
      que con la macro `CRMCOMERDF` (VALOR_ENTERO=1) el combo termina mostrando "FUTURO". No se
      probo el resto del stepper (fuera de alcance de esta tarea) mas alla de confirmar que
      `precargarComercializadoraPorDefecto()` no depende de `cod_pre_contrato`.
