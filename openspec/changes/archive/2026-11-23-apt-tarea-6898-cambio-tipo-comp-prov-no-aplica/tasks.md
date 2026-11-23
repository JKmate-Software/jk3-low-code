# Tasks

## 1. Corrección del guardado del tipo de comprobante

- [x] 1.1 En `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/eventos/1111210261-FORM_SCRIPTS.js`,
  función `continuarModificar()`: llamar a `ValidarNroComp` solo si `ddlTipoComprobanteNuevo` tiene valor y es
  distinto de `codTipoComprobante`; en el callback, aceptar si `resulVal.length > 0 && resulVal[0].RESULTADO == 1`
  (asigna `codTipoCompNuevo`), si no `BSAlert(resulVal[0].MENSAJE)` (o un mensaje genérico si vino vacío) y marcar
  la validación como fallida; `callbackError` con `BSAlert` en vez de `alert`; si falló, `return` antes de
  `PROC_GET_INTERNO_CBTE`. Editar el `.js` con el código completo y verificar releyéndolo en frío contra el original
  (diff solo en ese bloque).
- [x] 1.2 `compilar_y_previsualizar` (formulario 1111210261) con `exitoso: true`; verificar en una lectura fresca de
  `form.html` que el script contenga `resulVal[0].RESULTADO` y no `resulVal == 1`.
- [x] 1.3 En `continuarModificar()`: sin elección en `ddlTipoNroInterno`, mandar `tipoNroInternoOriginal` solo si es
  1 o 2; si no, 1. Editar el `.js` con el código completo, releerlo en frío (diff solo en esa asignación) y
  `compilar_y_previsualizar` con `exitoso: true`.

## 2. Verificación

- [x] 2.1 Testing automatizado (Playwright): `modificarComprobantesProveedores` ya está en
  `playwright/formularios.json`; el smoke genérico cubre la carga sin errores de JS. Correr
  `npm test -- -g "modificarComprobantesProveedores"` y verificar que pase.
- [x] 2.2 Testing con Claude in Chrome contra DESARROLLO: cargar un comprobante de factura de proveedor, (a) cambiarle
  el tipo a otro de factura → mensaje de éxito y `lblTipoComprobante` con el tipo nuevo tras recargar, confirmado con
  `SELECT COD_TIPO_COMPROBANTE FROM COMPROBANTES_PROVEEDORES` por `firebird-desarrollo`; (b) elegir el mismo tipo
  actual → guarda sin error; (c) elegir un tipo con el que el proveedor ya tenga ese número (si no hay caso, armarlo
  en `db-scripts/modificarComprobantesProveedores/datos-prueba/`) → `BSAlert` "Ya se ha cargado el comprobante de
  este Proveedor" y ningún dato cambia (fecha contable modificada en pantalla no se graba).
  - Hecho (2026-11-23), comprobante 21040 (proveedor 10171, `0-0000-00010DCU`, tipo 10696, contable 13/10/2026; el
    15205 tiene el mismo número con tipo 10704): (c) tipo 10704 + fecha contable 14/10 → "Ya se ha cargado el
    comprobante de este Proveedor", BD sin cambios; (a) tipo 10432 → "Proceso realizado exitosamente", BD 10432 y
    `lblTipoComprobante` "Factura Compras" al recargar; (b) mismo tipo 10432 → éxito; restaurado a 10696 desde el
    formulario. Para guardar hubo que elegir `ddlTipoNroInterno` = Factura: sin elección el formulario manda el tipo
    original 3 (los 10.042 facturas de DESARROLLO no tienen `CODIGO_COMP`/`CODIGO_HONORARIOS`) y `PROC_GET_INTERNO_CBTE`
    responde "TIPO NRO INTERNO ES INCORRECTO" (comportamiento introducido por la tarea 6854, fuera de este change).
- [x] 2.4 Repetir en DESARROLLO (Claude in Chrome) el caso (a) sobre el 21040 sin elegir `ddlTipoNroInterno` → mensaje
  de éxito, tipo grabado y `CODIGO_COMP`/`CODIGO_HONORARIOS` siguen nulos; restaurar a 10696 y volver a correr el
  smoke de Playwright del formulario.
- [x] 2.3 Verificación manual (desarrollador): tras el pase a tepic-prod, un cambio de tipo real desde el formulario
  se graba en `COMPROBANTES_PROVEEDORES`.
  - Hecho (2026-11-23), confirmado por el desarrollador con capturas (`workspace/D-6898/Screenshot_1.png` y
    `Screenshot_2.png`): comprobante `0-0000-00078989` (`COD_COMPROBANTE_PROVEEDOR` 22009, TIENDAS SORIANA) de
    "Factura Cajas Chicas" a "Factura Cajas Chicas No Deducible"; la request lleva `CODTIPOCOMPNUEVO` 10731 y
    `TIPONROINTERNO` 1, y la consulta de solo lectura en tepic-prod muestra `COD_TIPO_COMPROBANTE` 10731. El primer
    intento pareció fallar porque el navegador del cliente tenía la página cacheada con el JS viejo. El comprobante
    13901 del caso original sigue en 10696: lo corrige el usuario desde el formulario cuando quiera (no bloquea).

## Workflow follow-up

- Pasar `FORM_SCRIPTS` del formulario 1111210261 a tepic-prod (no hay scripts de BD).
- Archivar el change con `jkmate-archive`.
