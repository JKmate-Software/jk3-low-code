# Tasks

## 1. Base de datos

Scripts en `db-scripts/ordenescompra/pendientes/`. `jkmate-apply` los aplica en orden, con la
confirmación explícita del programador.

- [x] 1.1 Extraer el DDL actual de `PROC_GUARDAR_SEMI_COMPPROVEEDOR` a
      `db-scripts/ordenescompra/rollback/04-PROC_GUARDAR_SEMI_COMPPROVEEDOR-rollback.sql`
      (`extract_ddl` de `jk3-DESARROLLO` envuelto en `SET TERM`, guardado en UTF-8; se aplica por
      `firebird-desarrollo`, que translitera los acentos). Verificar que el cuerpo coincida con `04-…` salvo el bloque "ticket 74481".
- [x] 1.2 `01-PRV_GET_COTIZ_SEMI_COMP_PROV.sql`. Verificar con un `SELECT * FROM
      PRV_GET_COTIZ_SEMI_COMP_PROV(<semi>, NULL, NULL, NULL)` sobre tres comprobantes SEMI de
      prueba:
      - una factura en USD con cotización > 1 → `CONVIERTE = 1`;
      - una factura en moneda local → `CONVIERTE = 0`;
      - una NC en USD → `CONVIERTE = 0`.
- [x] 1.3 `02-PRV_CONV_SEMI_COMP_PROV_MON.sql`. Verificar sobre una SEMI de prueba (factura en USD,
      tres líneas exentas de 0,33, cotización 7.066,03, `DECIM_COMP` = 0) que cada línea quede en
      2.332, el exento de la cabecera en 6.996, `IMPORTE` de alícuotas sin cambios y
      `SEMI_DET_COMPROBANTES_PROV.COTIZACION` = 7.066,03. Hacerlo dentro de una transacción que se
      descarta.
- [x] 1.4 `03-PROC_GET_SEMI_COMP_PROV_TOT_MON.sql`. Verificar, sobre la misma SEMI y antes de
      convertir, que `TOTAL_LOCAL` = 6.996 y `TOTAL_MONEDA` = 0,99, y que la SEMI no cambie. Con
      moneda local, verificar que `TOTAL_LOCAL = TOTAL_MONEDA` y `CONVIERTE = 0`.
- [x] 1.5 `04-PROC_GUARDAR_SEMI_COMPPROVEEDOR.sql`. Antes de aplicar, verificar que los literales
      `'Nota de crédito'` sean iguales a los del rollback (charset, ver encabezado). Después,
      verificar que una factura en moneda local se grabe igual que antes:
      `COMPROBANTES_PROVEEDORES.TOTAL` = total de la SEMI.

> **Aplicado 2026-11-04 (DESARROLLO, `firebird-desarrollo`).** Corrección al aplicar: el 02 no
> asigna `SEMI_DET_COMPROBANTES_PROV.DESCUENTO`/`RECARGO` (son campos calculados, suma de sus
> `DESCUENTO_*`/`RECARGO_*`, que sí se convierten). DESARROLLO tiene `DECIM_COMP` = 2, así que 1.3 y
> 1.4 se verificaron con 2 decimales (línea 2.331,79, total 6.995,37). En lugar de una transacción
> descartable se grabaron comprobantes de prueba completos con `PROC_GUARDAR_SEMI_COMPPROVEEDOR`
> (`COD_PROVEEDOR` 1073741850, quedan en SEMI y en `COMPROBANTES_PROVEEDORES`):
> - 129251 `T74481-USD-A`: factura USD, 3 líneas exentas 0,33 a 7.066,03 → detalle 2.331,79 c/u,
>   `COTIZACION` del detalle 7.066,03, `TOTAL` 6.995,37 = `TOTAL_LOCAL` previo.
> - 129252 `T74481-GS-B`: factura Gs (cotización 7.200 inconsistente) → `CONVIERTE = 0`, grabada
>   en 1.100 (neto 1.000 + IVA 100) igual que la SEMI. Con `P_COD_MONEDA = 8` y `P_COTIZACION =
>   7066.03`, `PROC_GET_SEMI_COMP_PROV_TOT_MON` devuelve 7.772.633.
> - 129253 `T74481-NC-C`: NC USD → `CONVIERTE = 0`, grabada en 0,33 con su saldo a favor (el
>   literal `'Nota de crédito'` sigue matcheando).
> - 129254 `T74481-USD-D`: factura USD neto 1.000 + IVA 10 % 100 → neto 7.066.030, IVA 706.603,
>   `TOTAL` 7.772.633 = `TOTAL_LOCAL` previo; porcentaje de la alícuota sigue en 10.

## 2. Webservice y estructura del formulario `1002011537-ordenescompra`

- [x] 2.1 `crear_webservice_desde_procedure` con `PROC_GET_SEMI_COMP_PROV_TOT_MON`, linkeado al
      formulario. Verificar que figure en `dependencias/dependencias.json` y, con
      `consultar_parametros_webservice`, que los parámetros registrados sean
      `P_COD_COMPROBANTE_PROVEEDOR`, `P_COD_TIPO_COMPROBANTE`, `P_COD_MONEDA` y `P_COTIZACION`
      (gotcha de nombres de parámetro).
- [x] 2.2 `crear_control` con un INPUT TEXT (`COD_TIPO_CONTROL` 1) `totalMonedaLocal`, título "Total
      moneda local", `CLASE` `jk_Moneda`, `RESPONSIVE` `col-md-2`, solo lectura, oculto por
      defecto, junto a `total` (10020971, ORDEN 42; ubicarlo con `mover_control` si hace falta).
- [x] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`). Después, releer en frío
      `form.json`/`form.html` y verificar que `totalMonedaLocal` esté con su clase y su ubicación.

> Webservice 111741975. Control `totalMonedaLocal` = 1117412476, ORDEN 43 (entre `total` y
> `btnEditarAlicuotas`). `mover_control` con `nuevoControlAnteriorId` = `total` lo dejó **antes** de
> `total`; hubo que pasar el control siguiente (`btnEditarAlicuotas`) para que quede después.
> `VISIBLE` no está implementada en el motor: el solo lectura y el oculto por defecto de 2.2 van por
> JS en `FORM_ONLOAD` (ver 3.2).

## 3. JS del formulario (`eventos/1002011537-FORM_SCRIPTS.js`)

Editar el `.js` con el código completo y releerlo en frío contra el original (regla de escritura
sobre el VFS).

- [x] 3.1 Agregar `obtenerTotalMonedaLocal()`: llama al webservice `PROC_GET_SEMI_COMP_PROV_TOT_MON`
      con `P_COD_COMPROBANTE_PROVEEDOR = param_CodCompProvFacturacion`, `P_COD_TIPO_COMPROBANTE =
      $("#tipoCbte").val()`, `P_COD_MONEDA = $("#moneda").val()` y `P_COTIZACION =
      $("#cotizacion").val()`, con los vacíos como `undefined`. Chequear `resultados.length` y
      `RESULTADO`, mostrar `MENSAJE_ERROR` con `BSAlert` y devolver `{ convierte, totalLocal }`.
      Si `param_modalidad !== 'FACTURACIONPROVEEDORES'`, devolver `convierte: false` y
      `totalLocal` = `$("#total").val()`, sin llamar al webservice.
- [x] 3.2 En `calcularTotales()`, después de `$("#total").val(total)`, mostrar u ocultar
      `totalMonedaLocal` con el resultado de `obtenerTotalMonedaLocal()`. Antes de decidir dónde
      llamarla, confirmar que las SEMI ya tienen la línea en ese momento; si no, llamarla donde se
      sincronizan. Hacer lo mismo en el `onSelectItem` de `moneda` y en el cambio de `cotizacion`.
      Verificar en la vista previa: factura en USD → el control aparece con el total en Gs;
      factura en Gs → el control queda oculto.
      > Verificado 2026-11-04 tras Cerrar: 129256 (USD a 6.830) muestra 75.130; factura en
      > guaraníes (cotización 1, total 220.000) deja el control oculto.
- [x] 3.3 En `grabarFacturaProveedor()`, después de `setSemiProvUpdJK3` y solo en la modalidad
      factura, guardar `totalLocalFactura = obtenerTotalMonedaLocal().totalLocal` y usarlo para:
      - `param_Total`;
      - la rama de contado de `PRJ_FUTURO`/`PRJ_ODONTOS` (`cuentaExterna.Importe`,
        `movFondo.SALDO_HABER`, `movFondo.Total`).

      Las ramas NC/ND no cambian.
- [x] 3.4 En `continuarRetencionesGuardadas()` (rama factura contado), usar `totalLocalFactura` en
      lugar de `$("#total").val()` para `cuentaExterna.Importe`, `SALDO_HABER` y `Total`.
- [x] 3.5 Revisar cómo se consulta o reabre una factura ya grabada (`existeFacturaCompras()` y la
      carga desde `COMPROBANTES_PROVEEDORES`) y confirmar que muestre los importes grabados (Gs)
      sin volver a aplicar cotización y sin mostrar `totalMonedaLocal`. Si hiciera falta, ajustarlo
      según el requirement "Factura grabada en moneda local".

> **Sección 3, aplicada 2026-11-04.** Hallazgo: en la factura, la SEMI recién tiene las líneas
> después del botón Cerrar (`BTNCERRAR_CLICK`, evento que vive solo en la BD), no durante la carga.
> Decisión del desarrollador: mostrar `totalMonedaLocal` después de Cerrar (spec ajustado).
> - `FORM_SCRIPTS.js` (versiones 1359 a 1367 sobre la 1358): variable `totalLocalFactura`;
>   `obtenerTotalMonedaLocal()` (usa `param_CodCompProvFacturacion` o, si está vacío,
>   `codComprteProveedor`; devuelve también `error`) y `actualizarTotalMonedaLocal()` (muestra u
>   oculta `.parent()`); llamada al final de `calcularTotales()` y de `calcularTotalAlicuotas()`;
>   en `grabarFacturaProveedor()` corta si el cálculo falla. Además, `validarMontoCuota()` usa
>   `totalLocalFactura` en la factura: sin esto, el modal de cuotas compara contra el total en USD.
> - `FORM_ONLOAD.js` (versión 69): `totalMonedaLocal` de solo lectura, alineado a la derecha y
>   oculto; `change` de `cotizacion` → `actualizarTotalMonedaLocal()`.
> - `MONEDA_ONSELECTITEM` (control 10020860, `crear_evento_control`, v2): llama a
>   `actualizarTotalMonedaLocal()` después de setear la cotización y en la rama de moneda vacía.
> - `BTNCERRAR_CLICK` (control 100201020, v2): una línea `actualizarTotalMonedaLocal();` después de
>   `BSAlert("Facturacion cerrada correctamente");`. Se insertó con
>   `PROC_SET_EVENTO_PROC_SIST_CTRL` por SQL con `REPLACE` sobre la v1 (ok del
>   desarrollador), porque transcribir los 24.501 caracteres no salía exacto. Verificado por SQL:
>   v2 sin esa línea = v1. **Rollback de ambos eventos: la v1 sigue en
>   `PROCESOS_SIS_CONTROL_EVENTOS` (`COD_MODIFICACION` = 1).**
> - 3.5: el formulario solo carga comprobantes desde la SEMI (circuito de compras,
>   `cargarComprobanteProveedor`), nunca desde `COMPROBANTES_PROVEEDORES`, y `existeFacturaCompras()`
>   impide volver a grabar una factura existente. No hay reapertura que ajustar.
> - Falta la verificación en vista previa de 3.2 (va con la sección 4).

## 4. Verificación integral (DESARROLLO)

> **Dato de prueba (2026-11-04):** se insertó `PRJ_FUTURO` en `TABLA_PRECOMPILADORES` de DESARROLLO
> (antes: `PRJ_PARAGUAY`, `PRJ_PLENITUD`) para probar las ramas de FUTURO (4.2). Afecta a toda la
> base mientras esté. Al terminar: `DELETE FROM TABLA_PRECOMPILADORES WHERE PRECOMPILADOR = 'PRJ_FUTURO'`.

- [x] 4.1 Factura en USD, cuenta corriente: grabar una factura de neto 1.000 + IVA 100 a 7.066,03.
      Verificar que `totalMonedaLocal`, el total inicial del modal de cuotas, la suma de
      `CUOTAS_PROVEEDORES` y `COMPROBANTES_PROVEEDORES.TOTAL` coincidan, y que `COD_MONEDA` y
      `COTIZACION` queden grabados.
      > Verificado 2026-11-04 con la 129256 (USD 10 + IVA 1 a 6.830, "CREDITO AL MES"): pantalla,
      > modal de cuotas, `TOTAL` grabado y crédito 36231 (2 cuotas de 37.565) en 75.130; neto 68.300,
      > alícuota IVA 6.830, detalle con `COTIZACION` 6.830; `COD_MONEDA` 8 y `COTIZACION` 6.830
      > conservados; asiento cuadrado (debe = haber = 75.130). Las cuotas se ligan por
      > `CREDITOS_PROVEEDORES.COD_COMPROBANTE_PROVEEDOR`, no por la columna homónima de `CUOTAS_PROVEEDORES`.
- [ ] 4.2 Factura en USD, contado (con `PRJ_FUTURO`): verificar que el movimiento de fondos se abra
      con el total en Gs y que el movimiento grabado coincida con `COMPROBANTES_PROVEEDORES.TOTAL`.
- [ ] 4.3 Cancelar y volver a grabar: tocar Grabar, cancelar el modal de cuotas, volver a tocar
      Grabar y confirmar. Verificar que el comprobante quede convertido una sola vez.
      > 2026-11-04: hecho con la 129257 (Gs): tras cancelar y regrabar, un solo crédito y cuotas por
      > 220.000. Falta repetirlo con una factura en USD, que es donde importa la doble conversión.
- [ ] 4.4 No regresión: una factura en Gs y una NC/ND en USD se graban igual que antes, sin
      conversión.
      > 2026-11-04: factura en Gs OK (129257: neto 200.000, IVA 20.000, total 220.000, cotización 1,
      > detalle sin convertir, cuotas 2 × 110.000). Falta la NC/ND en USD.

## 5. Testing automatizado (Playwright)

- [ ] 5.1 `ordenescompra` ya está en `playwright/formularios.json`, así que lo cubre el smoke
      genérico y no hay spec nuevo. Correr `npm test -- -g "ordenescompra"` (toolchain aparte, ver
      `playwright/README.md`) y verificar que pase.

## 6. Verificación manual

- [ ] 6.1 Ubicación y formato visual de `totalMonedaLocal` junto a `total` (`jk_Moneda`, símbolo de
      moneda local), en pantalla ancha y angosta. Necesita confirmación del desarrollador, con
      captura.
