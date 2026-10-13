## 1. Base de datos

- [x] 1.1 Crear `PROC_GET_TERCERO_X_ASIENTO_MOD` con el script
  `db-scripts/asientos_modulos/pendientes/PROC_GET_TERCERO_X_ASIENTO_MOD.sql` (ejecución con confirmación
  del programador según el flujo de seguridad de datos). Verificar con `firebird-lectura`/`query_database`
  `SELECT * FROM PROC_GET_TERCERO_X_ASIENTO_MOD(n)` para 1332082 (Proveedor / OMNI S.A. / 20234309162),
  1332084 (Cliente / CASTILLO ISACIA / 5597778), 1331984 (nulos, `RESULTADO = 1`) y `NULL` (`RESULTADO = 0`).

## 2. Webservice

- [x] 2.1 `crear_webservice_desde_procedure` con `PROC_GET_TERCERO_X_ASIENTO_MOD` linkeándolo a 1111111530;
  verificar que aparece en `dependencias/dependencias.json` y anotar con `consultar_parametros_webservice`
  el nombre registrado del parámetro de entrada.

## 3. Controles

- [x] 3.1 `crear_control` TEXT `terceroAsiento` (título "Proveedor", sin `CAMPO`, deshabilitado,
  `RESPONSIVE` `col-md-6`) dentro de `CONTROL_FORM_10084194`, después de `comprobanteProveedor`
  (`mover_control` si hace falta).
- [x] 3.2 `crear_control` TEXT `documentoTercero` (título "CUIT/NIT", sin `CAMPO`, deshabilitado,
  `RESPONSIVE` `col-md-4`) a continuación de `terceroAsiento`.
- [x] 3.3 `compilar_y_previsualizar`, esperar `exitoso: true` y releer en fresco `form.json` (ambos IDs dentro
  de `CONTROL_FORM_10084194`, sin `CAMPO`) y `form.html` (ambos como `<input>` deshabilitado; anotar el
  selector del contenedor y del label para el JS).

## 4. Eventos

- [x] 4.1 Agregar `mostrarTerceroAsiento(codAsiento)` en `eventos/1111111530-FORM_SCRIPTS.js` según
  design.md (decisión 4): limpia/oculta, `WebserviceJKMT.Ejecutar('PROC_GET_TERCERO_X_ASIENTO_MOD', ...)`,
  valida respuesta y `RESULTADO`, títulos según `TIPO_TERCERO`, descarta respuestas de un registro anterior.
- [x] 4.2 Editar `eventos/1111111530-FORM_ONLOADRECORD.js`: con `row` llamar a
  `mostrarTerceroAsiento` con el código del asiento (confirmar la clave de `COD_ASIENTO` en `row`); sin
  `row` llamarla sin código para ocultar. Mantener intacta la lógica actual (`nroComprobante`,
  `CONTROL_FORM_1117411126`). Además `FORM_ONLOAD` llama a `mostrarTerceroAsiento(ABMForm.clave)`: al abrir
  por URL (`estado=3&clave=...&modoabm=1`) los controles no aparecían solo con `FORM_ONLOADRECORD`; así el
  resultado es el mismo sea cual sea el orden de los eventos (sin clave oculta, con clave muestra).
- [x] 4.3 `compilar_y_previsualizar`, esperar `exitoso: true` y releer en fresco `form.html` buscando
  `mostrarTerceroAsiento` y `PROC_GET_TERCERO_X_ASIENTO_MOD`. (`form.html` no embebe el JS de eventos: se
  verificó la persistencia releyendo los `.js` y `eventos/eventos.json`.)

## 5. Testing automatizado (Playwright)

- [x] 5.1 `asientos_modulos` ya está en `playwright/formularios.json`: lo cubre el smoke genérico, sin spec
  nuevo. Correr `npm test -- -g "asientos_modulos"` y confirmar verde. Corrido el 2026-10-09 como
  `npm test -- specs/_smoke.spec.js -g "1111111530-asientos_modulos" --project=DESARROLLO` (sin filtrar por
  archivo, `visualizacion_datos_contratos_ss2.spec.js` corta la carga con `loadConfig is not a function`,
  ajeno a este change): 1 passed, sin errores de consola.

## 6. Testing con Claude in Chrome

> Ejecutadas a mano por el desarrollador el 2026-10-09 (paso a paso con DevTools), todas OK. Tras 6.3 se
> verificó por SELECT que el asiento 1332082 conserva cabecera y detalle (20000 / 200000 / 220000).

- [x] 6.1 Abrir el ABM directo con los asientos 1332082, 1332084 y 1331984 y verificar los escenarios de
  `specs/asientos_modulos/tercero-asiento-modulo/spec.md` (valores, títulos, oculto sin tercero), navegar
  de un asiento con tercero a uno sin tercero, e iniciar un alta (controles ocultos).
- [x] 6.2 Abrir "Ver Asiento" desde `generadorAsientosCompras` (asiento de compras) y desde
  `administradorAsientosVentas` (asiento de ventas) y verificar que se ve el tercero.
- [x] 6.3 Guardar el asiento 1332082 sin cambios de contenido (o con un cambio que se revierte) y verificar
  que guarda sin error y que los controles de tercero no son editables.

## 7. Verificación manual

- [x] 7.1 Layout del panel "Detalle del asiento modulo" con los controles visibles (alineación con
  Talonario / Nro. Comprobante / Comprobante Proveedor): confirmación del desarrollador con captura.
  Capturas en `workspace/`: compras 1332082 (Proveedor OMNI S.A. / CUIT/NIT 20234309162), ventas 1332084
  (Cliente CASTILLO ISACIA / Nro. Documento 5597778), sin tercero 1331984 (controles ocultos).
