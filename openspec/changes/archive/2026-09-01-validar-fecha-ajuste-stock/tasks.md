## 1. Implementación

- [x] 1.1 En `eventos/1111210209-111121270-CONTROL_FORM_111121270_CLICK.js` (evento ya existente,
      editar el `.js` directamente), agregar una validación de `$("#txtFechaStock").val()` junto a
      las validaciones existentes de tipo de comprobante y selección de grilla: si está vacío, mostrar
      `BSAlert("Favor indicar la fecha de stock")` (o mensaje equivalente al patrón de
      `validarBuscador()`) y hacer `return false;` antes de abrir el `BSConfirm()` que llama a
      `GuardarAjusteStock()`.
- [x] 1.2 Confirmar que `GuardarAjusteStock()` (`eventos/1111210209-FORM_SCRIPTS.js:219-261`) ya no
      puede alcanzar la línea `Param.FECHA = moment($("#txtFechaStock").val(), "DD/MM/YYYY")...` con
      el input vacío una vez agregada la validación de 1.1 — no requiere cambios adicionales en esa
      función.

## 2. Testing

- [X] 2.1 Testing con Claude in Chrome: abrir el formulario AjusteInventario en la instancia local,
      seleccionar tipo de comprobante y al menos un artículo en `GRID_ARTICULOS`, dejar
      `txtFechaStock` vacío, confirmar "¿ESTA SEGURO QUE DESEA ACTUALIZAR EL STOCK?" y verificar que
      aparece el `BSAlert()` de fecha obligatoria y que no se dispara la llamada al webservice
      AjusteInventario (revisar la consola/network, no debe verse el request con
      `_nombreMetodo_: "PROC_GEN_COMP_AJUSTE_STOCK"` ni `FECHA: "Invalid date"`).
- [X] 2.2 Repetir el mismo flujo completando `txtFechaStock` con una fecha válida y confirmar que el
      ajuste se genera con éxito (mensaje "El proceso fue realizado con éxito") — caso de regresión
      del camino feliz.
- [X] 2.3 Testing automatizado (Playwright): crear/actualizar
      `playwright/specs/ajuste_inventario.spec.js` cubriendo ambos escenarios de
      `specs/ajuste_inventario/validacion-fecha-ajuste-stock/spec.md` — confirmar sin fecha (se
      bloquea con alerta, no se llama al webservice) y confirmar con fecha completa (se llama al
      webservice con `Param.FECHA` en formato `YYYY-MM-DD`).
