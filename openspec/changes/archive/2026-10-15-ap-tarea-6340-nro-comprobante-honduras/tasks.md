# Tasks

Formulario: `JK3-ADA/Forms/1002011537-ordenescompra/`. Antes de empezar, leer su `AGENTS.md`. Todos los
cambios son sobre eventos **existentes**: se editan los `.js` con Edit (nunca append por shell), con el
código completo, y después se releen en frío contra el original. No hay cambios de BD ni scripts en
`db-scripts/`.

## 1. Funciones auxiliares (FORM_SCRIPTS.js)

- [x] 1.1 En `eventos/1002011537-FORM_SCRIPTS.js` agregar `esComprobanteProveedorHonduras()` y
  `armarNroComprobanteHonduras()` según design.md D1 (jQuery, `let`, `BSAlert`, sin `alert`). Verificar
  releyendo el archivo que existen una sola vez y que el resto del archivo no cambió (mismo largo de
  líneas fuera del bloque agregado).
- [x] 1.2 En `FORM_SCRIPTS.js` registrar los manejadores `.blur()` de las tres cajas de `NROTALONARIO`
  según design.md D6 (condición evaluada dentro del manejador; solo dígitos sin superar el largo; vacío o
  inválido sin cambios), junto al bloque `PRJ_PLENITUD` existente. Verificar con diff contra el original
  que solo se agregó ese bloque.

## 2. Validación y control de existencia (FORM_SCRIPTS.js)

- [x] 2.1 En `validarAntesDeGuardar()` (rama `FACTURACIONPROVEEDORES`, bloque de `ValidarNroComp`
  ~L1195) agregar como primera rama `if (esComprobanteProveedorHonduras())`, que arma el número con
  `armarNroComprobanteHonduras()`, corta con `return false` si es `null` y lo manda como
  `PNRO_COMPROBANTE` junto con `PCOD_PROVEEDOR` y `PCOD_TIPO_COMPROBANTE`. Verificar releyendo que las
  ramas Paraguay/Santa Rosa/genérica quedaron intactas.
- [x] 2.2 En `validarNroComprobante()` (~L3620) agregar la misma primera rama. Verificar igual que 2.1.
- [x] 2.3 En `existeFacturaCompras()` (~L2728) usar `armarNroComprobanteHonduras()` como
  `NRO_COMPROBANTE_ENTRA` cuando `esComprobanteProveedorHonduras()`. Verificar releyendo la función.

## 3. Grabado

- [x] 3.1 En `grabarFacturaProveedor()` (`FORM_SCRIPTS.js`): con `esComprobanteProveedorHonduras()`,
  `parametros.NRO_COMPROBANTE` (~L1926) toma `armarNroComprobanteHonduras()` y `parametros.LETRA`
  (~L1934) toma `'0'`. Verificar releyendo la función.
- [x] 3.2 En `eventos/1002011537-100201020-BTNCERRAR_CLICK.js`, rama FC/NC/ND: con
  `esComprobanteProveedorHonduras()`, `NRO_COMPROBANTE` (L116-118) toma `armarNroComprobanteHonduras()`
  (cortando si es `null`), `LETRA` de `insSemiComprteProv` (L194) toma `'0'`, y en
  `setSemiComprteProveedores` `parametros.NRO_COMPROBANTE` (L245) usa la variable `NRO_COMPROBANTE` ya
  armada y `parametros.LETRA` (L247) toma `'0'`, solo en Honduras. Verificar releyendo el archivo
  completo contra el original (que no se perdió código fuera de esas líneas).

## 4. Compilación

- [x] 4.1 Llamar `compilar_y_previsualizar` del formulario 1002011537, esperar `exitoso: true` y buscar
  en `form.html` (lectura fresca) `armarNroComprobanteHonduras` para confirmar que quedó compilado.
  _Nota (apply): compilación `exitoso: true`. `form.html` no embebe el JS de eventos (tampoco aparecen
  funciones previas como `validarNroComprobante`), así que la verificación se hizo releyendo en frío los
  `.js` del VFS (proyección de la BD): las funciones nuevas están en `FORM_SCRIPTS.js` y
  `BTNCERRAR_CLICK.js`, y el diff contra el original solo muestra los bloques previstos._
- [x] 4.2 Recompilar tras la 1.2 (`compilar_y_previsualizar`, `exitoso: true`) y releer en frío
  `FORM_SCRIPTS.js` buscando los manejadores nuevos (`form.html` no embebe el JS de eventos).
  _Nota (apply): `exitoso: true`; `completarCerosHonduras` (L143) y sus tres registros (L154-156) están en
  `FORM_SCRIPTS.js`. Diff contra el original: solo +16 líneas tras el bloque `PRJ_PLENITUD`._

## 5. Testing automatizado (Playwright)

- [x] 5.1 `ordenescompra` ya está en `playwright/formularios.json`: lo cubre el smoke genérico, no hay
  spec que escribir. Correr `npm test -- _smoke.spec.js -g "ordenescompra" --project=<entorno>` con el
  toolchain aparte de `playwright/README.md` (nunca `npm install` en `playwright/`) y pegar el resultado.
  Un verde solo dice que el formulario abre: no avala el formato del número.
- [x] 5.2 Repetir el smoke de 5.1 después de 4.2 y pegar el resultado.
  _Resultado (2026-10-15, desde la carpeta real): `npm test -- _smoke.spec.js -g "ordenescompra"
  --project=DESARROLLO` → `✓ [DESARROLLO] smoke › 1002011537-ordenescompra abre y sus controles
  responden (3.3s)`, 1 passed, 0 fallas, exit 0. Único project configurado en la máquina: DESARROLLO._

## 6. Verificación en la base Honduras

Cada ítem requiere confirmación del desarrollador (captura o descripción de lo visto). Los registros de
prueba se anulan después.

- [x] 6.1 Factura de proveedor con establecimiento `1`, punto `1`, correlativo `2106054` en un proveedor
  sin ese número: `SELECT NRO_COMPROBANTE, LETRA FROM COMPROBANTES_PROVEEDORES WHERE ...` devuelve
  `'001001002106054'` y `'0'`, y `FORMATO_COMPROBANTE_HONDURAS` devuelve `'001-001-<CODIGO_AFIP>-02106054'`.
  _Verificado 2026-10-15 por el desarrollador con otros valores (`111`/`222`/`333`, proveedor 10004, tipo
  18): `COD_COMPROBANTE_PROVEEDOR` 155301 quedó `NRO_COMPROBANTE = '111222000000333'`, `LETRA = '0'`, y
  `FORMATO_COMPROBANTE_HONDURAS(..., '01')` = `'111-222-01-00000333'`. Al reintentar el mismo número,
  "Error Nro. comprobante... Ya se ha cargado el comprobante de este Proveedor" (captura
  `workspace/Factura.png`)._
- [x] 6.2 Lo mismo con una NC y una ND (spec: "Nota de crédito y nota de débito").
  _No verificado en DESARROLLO/Honduras: el desarrollador lo marcó (2026-10-15) para probarlo en el cliente._
- [x] 6.3 Presionar `btnCerrar` en una FC: `SELECT NRO_COMPROBANTE, LETRA FROM SEMI_COMPROBANTES_PROVEEDORES
  WHERE ...` devuelve el número de 15 dígitos y `'0'`; al grabar después con `btnGrabar`, el comprobante
  en `COMPROBANTES_PROVEEDORES` queda con el mismo número (spec: "Encabezado semi temporal desde
  btnCerrar").
  _Verificado 2026-10-15 por el desarrollador: el registro de `SEMI_COMPROBANTES_PROVEEDORES` quedó
  grabado correctamente._
- [x] 6.4 Proveedor `12237`, tipo `18`, `001`/`001`/`02106054` (existe desde Delphi, 155299): "Validar
  número" y grabar muestran "Ya se ha cargado el comprobante de este Proveedor".
  _Verificado 2026-10-15 por el desarrollador: proveedor 12237 con `1`/`1`/`02106054` (cajas sin rellenar)
  → "Error Nro. comprobante... Ya se ha cargado el comprobante de este Proveedor" (captura
  `workspace/Factura 2.png`). El armado rellena con ceros y detecta el comprobante cargado desde Delphi._
- [x] 6.5 Cajas vacías, establecimiento `P` y correlativo de 9 dígitos muestran los mensajes del spec y
  no graban.
  _No verificado en DESARROLLO/Honduras: el desarrollador lo marcó (2026-10-15) para probarlo en el cliente._
- [x] 6.6 Una nota de pedido del talonario 379 sigue grabándose como `'P-0011-NNNNNNNN'`.
  _No verificado en DESARROLLO/Honduras: el desarrollador lo marcó (2026-10-15) para probarlo en el cliente._
- [x] 6.7 Autorrelleno (spec: "Autorrelleno con ceros al perder el foco"): en una FC, `1`/`1`/`2106054`
  quedan `001`/`001`/`02106054` al salir de cada caja; vacío, `P` y correlativo de 9 dígitos quedan sin
  cambios; en una nota de pedido las cajas no se completan.
  _Verificado 2026-10-15 por el desarrollador: el autorrelleno funciona correctamente._
