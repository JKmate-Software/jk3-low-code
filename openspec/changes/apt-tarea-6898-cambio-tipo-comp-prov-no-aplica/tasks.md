# Tasks

## 1. Corrección del guardado del tipo de comprobante

- [ ] 1.1 En `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/eventos/1111210261-FORM_SCRIPTS.js`,
  función `continuarModificar()`: llamar a `ValidarNroComp` solo si `ddlTipoComprobanteNuevo` tiene valor y es
  distinto de `codTipoComprobante`; en el callback, aceptar si `resulVal.length > 0 && resulVal[0].RESULTADO == 1`
  (asigna `codTipoCompNuevo`), si no `BSAlert(resulVal[0].MENSAJE)` (o un mensaje genérico si vino vacío) y marcar
  la validación como fallida; `callbackError` con `BSAlert` en vez de `alert`; si falló, `return` antes de
  `PROC_GET_INTERNO_CBTE`. Editar el `.js` con el código completo y verificar releyéndolo en frío contra el original
  (diff solo en ese bloque).
- [ ] 1.2 `compilar_y_previsualizar` (formulario 1111210261) con `exitoso: true`; verificar en una lectura fresca de
  `form.html` que el script contenga `resulVal[0].RESULTADO` y no `resulVal == 1`.

## 2. Verificación

- [ ] 2.1 Testing automatizado (Playwright): `modificarComprobantesProveedores` ya está en
  `playwright/formularios.json`; el smoke genérico cubre la carga sin errores de JS. Correr
  `npm test -- -g "modificarComprobantesProveedores"` y verificar que pase.
- [ ] 2.2 Testing con Claude in Chrome contra DESARROLLO: cargar un comprobante de factura de proveedor, (a) cambiarle
  el tipo a otro de factura → mensaje de éxito y `lblTipoComprobante` con el tipo nuevo tras recargar, confirmado con
  `SELECT COD_TIPO_COMPROBANTE FROM COMPROBANTES_PROVEEDORES` por `firebird-desarrollo`; (b) elegir el mismo tipo
  actual → guarda sin error; (c) elegir un tipo con el que el proveedor ya tenga ese número (si no hay caso, armarlo
  en `db-scripts/modificarComprobantesProveedores/datos-prueba/`) → `BSAlert` "Ya se ha cargado el comprobante de
  este Proveedor" y ningún dato cambia (fecha contable modificada en pantalla no se graba).
- [ ] 2.3 Verificación manual (desarrollador): tras el pase a tepic-prod, el usuario repite el cambio de tipo del
  comprobante `0-0000-BE59DF40` (`COD_COMPROBANTE_PROVEEDOR` 13901) y confirma con captura que
  `ver_comprobantes_proveedores` muestra el tipo nuevo.

## Workflow follow-up

- Pasar `FORM_SCRIPTS` del formulario 1111210261 a tepic-prod (no hay scripts de BD).
- Archivar el change con `jkmate-archive`.
