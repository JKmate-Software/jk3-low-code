# 70190 — Diff de JS de `abm/pago_masivo_proveedores` (1000010288): DESARROLLO vs producción Plenitud

Change: `dm-ticket-70190-importe-pago-masivo`. Comparación de solo lectura hecha el 2026-12-10, antes del despliegue.

## 1. Qué se comparó

| Evento | DESARROLLO | plenitud-prod | Longitud (chars) DES / PROD |
|---|---|---|---|
| FORM_SCRIPTS (tipo 1030) | ID 173382 (COD_MODIFICACION 520, 2026-11-30 17:42) | ID 43766 (COD_MODIFICACION 1, 2026-06-06 17:24) | 37.515 / 32.888 |
| FORM_ONLOAD (tipo 1000) | ID 173381 (2026-11-30 17:42) | ID 43765 (2026-06-06 17:24) | 1.605 / 1.439 |
| Grilla 100011965, ONPINTARCELDA (tipo 4000, `PROCESOS_SIS_CONTROL_EVENTOS`) | ID 357823 (2026-12-10 11:06) | ID 128267 (2026-06-06) | 4.857 / 4.441 |
| Grilla, SELECCIONFILA (2010) / SELECCIONMULTIPLE (5001) | ID 357822 / 357824 | ID 128266 / 128268 | 38 / 38 y 43 / 43 |
| Columna 9 `IMPORTE_A_PAGAR` (`DET_PROC_SIS_CONTROL_EVENTOS`): KEYUP 14, BLUR 16, CHANGE 17, SELECCIONFILA 2010, ONOBTENERVALOR 5000 | IDs 34400–34404 (2026-11-30) | IDs 12690–12694 (2026-06-06) | ver sección 4 |

- Al tomar el formulario hoy a las 11:06, DESARROLLO insertó versiones nuevas de todos los eventos: FORM_SCRIPTS 173813, ONLOAD 173812 y columna 9 34761–34765. Tienen las mismas longitudes, y la copia montada en `JK3-ADA/Forms/1000010288-pago_masivo_proveedores/eventos/` es idéntica byte a byte a lo extraído de 173382/173381 y 34400–34404. El contenido comparado es el vigente.
- Los textos de cada base se extrajeron sin modificaciones y la longitud coincide con `CHAR_LENGTH`. Archivos en `C:\Users\User\AppData\Local\Temp\claude\s\344681236303\scratchpad\70190\` (`des-1030.js`, `prod-1030.js`, `des-1000.js`, `prod-1000.js`, `des-4000-onpintarcelda.js`, `prod-4000-onpintarcelda.js`).
- `git diff --no-index --stat prod-1030.js des-1030.js`: 163 líneas cambiadas (133 inserciones y 30 eliminaciones).

## 2. FORM_SCRIPTS, función por función

Notación: "+" indica lo que agrega DESARROLLO y "−" lo que tiene producción y DESARROLLO no.

| Función / bloque | Estado | Diferencia concreta | Clasificación |
|---|---|---|---|
| Código de nivel superior | distinta | + `var dsRecarGrid;` global, que en prod era implícita dentro de `asignarPeriodosPagos` | ajena (inocua) |
| `cargarLabelFiltroPagoActual`, `validarUsuarioCaja` | igual | — | — |
| `cargarPagosMasivosFiltros` | distinta | (a) Firma: + `periodoPagoFiltro, soloPeriodoAsig`. (b) + parámetros `PCOD_PERIODO_PAGO`; `SOLO_PERIODO_ASIG` (siempre se envía, 1 o 0); `FILTRO_SUBCATEGORIA_PROVEEDOR` (si `#checkporsubcategoria` está tildado, usa `GetFilaSelec("grilla_subcategoria_filtro", …)` y llama `PROC_LLENAR_TABLA_TEMP_FILTRO`); `FECHA_GEN` desde `#txtFecGen`; `INCONCEPTO` desde `#txtConcepto`. (c) WS `PROC_GET_PAGOS_MASIVOS_JK3SR` en lugar de `PROC_GET_PAGOS_MASIVOS_JK3` si `existePrecompilador("PRJ_SANTA_ROSA")`. (d) En el resultado, `PERIODO_PAGO` se envuelve en `<span style="color: darkgreen;">…</span>`. (e) + `dsRecarGrid = resultados;` | ajena |
| `actualizarSemiPagosMasivos`, `cargarDDLTipoComprobante`, `CargarDdl`, `CargarComboTalonario`, `CargarCombosCuentas`, `SeleccionaCuentaDebeyCuentaHaberAsociadoTipoCom`, `VerificarFechaVencimientoMayorAlActual`, `CargarCombosChequeras`, `VerificarCuentaHaber`, `ObtenerTipoChequera`, `CargarComboNroChequeInicial` | igual | — | — |
| `GuardarGrillaPagosMasivos` | distinta | − `parseFloat(datos[idx].IMPORTE_A_PAGAR) > 0` → `datos[idx].IMPORTE_A_PAGAR > 0`; − `parseFloat(formatearNumero(importeAPagar))` → `importeAPagar` sin conversión; − `codSemiPagosMasivos = parseFloat(datos[idx].ORDEN)` → `= datos[idx].ORDEN` | importe numérico (el cambio de `ORDEN` es trivial y va en la misma tanda) |
| `generarFiltroPagoMasivo` | distinta | (a) WS `PROC_VALIDAR_PAGOS_MASIV_JK3_ST` en lugar de `PROC_VALIDAR_PAGOS_MASIV_JK3` si `existePrecompilador("PRJ_SANTA_ROSA")`. (b) Después de `FORM_ONLOAD()`, + `$("#dtFechaPago").val(moment(fechaPago,"YYYY-MM-DD").format('DD/MM/YYYY'));`, que restaura la fecha de pago usada en lugar de dejar la de hoy que pone el ONLOAD | ajena: (a) precompilador, (b) UX de la fecha de pago, no relacionada con vencimientos |
| `ContinuarConReport`, `continuarReporteCheques`, `continuarReporteMovimiento`, `limpiarProveedores` | igual | — | — |
| `SeleccionarGridSemiPago` | distinta | (a) − `fila.IMPORTE_A_PAGAR = formatearNumeroinicio(parseFloat(importePagar))` → `parseFloat(importePagar) \|\| 0` (la línea vieja queda comentada). (b) + `if (existePrecompilador("PRJ_SANTA_ROSA")) importePagar = fila.SALDO;` (Santa Rosa ignora `MONTO_PAGO_COMI`). `parseFechaSegura` anidada: igual en las dos bases | (a) importe numérico; (b) ajena (precompilador) |
| `SeleccionarTodoGridSemiPago` | distinta | Igual que la anterior: (a) `formatearNumeroinicio(...)` → `parseFloat(importePagar) \|\| 0`; (b) + bloque `PRJ_SANTA_ROSA` → `importePagar = fila.SALDO` | (a) importe numérico; (b) ajena (precompilador) |
| `actualizarTotalAcumulado` | distinta | − `parseFloat(IMPORTE_A_PAGAR.replace(/\./g,'').replace(/,/g,'.'))` → `parseFloat(totalAcumulado) + parseFloat(IMPORTE_A_PAGAR)`; − `txtImporteSeleccionado = formatearNumeroinicio(totalAcumulado)` → `totalAcumulado.toFixed(2)`. Efecto visible: el total seleccionado se muestra sin separador de miles y con punto decimal (`1250000.00` en vez de `1.250.000,00`) | importe numérico |
| `HabilitarCampos` | igual | — | — |
| `actualizarImporteAPagar` | distinta | Solo cambian las dos reasignaciones de tope: `formatearNumeroinicio(fila.SALDO)` → `fila.SALDO`, en "monto superior al total" y "pago parcial solo en el último". **El parseo de fechas con `new Date(FECHA_VENCIMIENTO)` es idéntico en las dos bases**: el defecto de fechas está también en producción y lo corrige este change | importe numérico |
| `emparejarPagosMasivos` | igual | — | — |
| `asignarPeriodosPagos` | distinta | (a) Firma `asignarPeriodosPagos(codPeriodoPago)`: `COD_PERIODO_PAGO` pasa a ser el argumento (`null` → `undefined`) en vez de `$("#periodopago").val()`. (b) Después del éxito, en vez de recargar con `CallWebService("PROC_GET_PAGOS_MASIVOS", paramRecarGrid)`, pone en 0 `txtCantSeleccionado` y `txtImporteSeleccionado`, rearma todos los filtros (lee `#ddlTipoComprobante`, `#periodopagofiltro` y `SOLO_PERIODO_ASIG.checked`) y llama a `cargarPagosMasivosFiltros(…, periodoPagoFiltro, soloPeriodoAsig)` | ajena |
| `llenar_Subcategoria` | solo DESARROLLO | `CallWebService("SUBCATEGORIAS_PROVEEDORES", {})` → llena `grilla_subcategoria_filtro` | ajena |
| `GetFilaSelec` | solo DESARROLLO | Helper: une con "," el campo pedido de las filas seleccionadas de una grilla | ajena |

No hay funciones que estén solo en producción.

### Datos verificados para evaluar lo ajeno en Plenitud

- **Controles que el JS de DESARROLLO referencia y que no existen en el formulario de plenitud-prod** (`PROCESOS_SISTEMAS_CONTROLES`, `COD_PROCESO_SISTEMA` 1000010288): `grilla_subcategoria_filtro`, `checkporsubcategoria`, `txtFecGen`, `txtConcepto`, `SOLO_PERIODO_ASIG`, `periodopagofiltro` y `CONTROL_FORM_112333125`. Sí existen en las dos: `periodopago`, `asignar_periodo`, `COD_PERIODO_PAGO`, `chkAllCategories`, `fechaVencDesde/Hasta` y `dtFechaPago`.
- **Llamadores en plenitud-prod** (eventos de control vigentes):
  - `ASIGNAR_PERIODO_CLICK` (ID 128255) llama `asignarPeriodosPagos()` **sin argumento**. En DESARROLLO pasa `$("#periodopago").val()`, y el botón `DESASIGNAR_PERIODO` (que no existe en prod) pasa `null`.
  - `CONTROL_FORM_100011953_CLICK` (ID 128264, Buscar) llama `cargarPagosMasivosFiltros` con 17 argumentos, sin `periodoPagoFiltro` ni `soloPeriodoAsig`.
- **Parámetros del SP `PROC_GET_PAGOS_MASIVOS_JK3`**: son iguales en las dos bases, y ninguna tiene `PCOD_PERIODO_PAGO`, `SOLO_PERIODO_ASIG`, `FILTRO_SUBCATEGORIA_PROVEEDOR`, `FECHA_GEN` ni `INCONCEPTO`. DESARROLLO ya los envía, así que el webservice los descarta. No se verificó la definición del WS en sí. `PROC_LLENAR_TABLA_TEMP_FILTRO(CLAVES)` existe en prod.
- **Precompiladores** (`PRJ_SANTA_ROSA`, `PRJ_FUTURO`): no se verificó cuáles tiene activos Plenitud. Si Plenitud no tiene `PRJ_SANTA_ROSA`, los bloques condicionados a ese precompilador no hacen nada allí.

### Qué pasaría en Plenitud con solo el FORM_SCRIPTS de DESARROLLO (más el arreglo)

1. **`asignarPeriodosPagos`: riesgo alto.**
   - El click de prod no pasa argumento, así que `COD_PERIODO_PAGO` viaja `undefined`. En DESARROLLO, `null`/`undefined` es justamente lo que usa "Desasignar período": "Asignar" pasaría a desasignar, o a fallar según cómo trate el SP el período vacío.
   - Después del éxito, `SOLO_PERIODO_ASIG.checked` da `ReferenceError`, porque el control no existe en prod. La grilla no se recarga.
   - En prod, el botón `#asignar_periodo` solo se ve con `PRJ_FUTURO` (ONLOAD de prod). Si Plenitud no lo tiene, el botón está oculto y el riesgo queda latente.
2. **`cargarPagosMasivosFiltros` (Buscar): riesgo bajo, a probar.**
   - `$("#txtFecGen").val()` da `undefined`, y `undefined !== ""` es verdadero. Por eso se envía `FECHA_GEN = moment(undefined,"DD/MM/YYYY").format(...)`, o sea `"Invalid date"`, e `INCONCEPTO = undefined`.
   - `SOLO_PERIODO_ASIG = 0` se envía siempre.
   - El SP no recibe ninguno de estos parámetros. Si el WS los ignora, como en DESARROLLO, no hay efecto. Conviene probarlo en `plenitud-test`.
   - Además, `PERIODO_PAGO` se ve en verde si el SP lo devuelve.
3. **`generarFiltroPagoMasivo`**: después de procesar, la fecha de pago queda en la que se usó, no en la de hoy (UX). La rama `_ST` solo corre con Santa Rosa.
4. **Bloques `PRJ_SANTA_ROSA`** en `SeleccionarGridSemiPago` y `SeleccionarTodoGridSemiPago`, y WS `…JK3SR`/`…JK3_ST`: no hacen nada si Plenitud no tiene ese precompilador.

## 3. FORM_ONLOAD

| Diferencia | Clasificación |
|---|---|
| + `FuncionesGrillas.modoMultiseleccion(1, 'grilla_subcategoria_filtro');`. Esa grilla no existe en prod; según cómo maneje `FuncionesGrillas` una grilla inexistente, podría cortar el ONLOAD en ese punto | ajena |
| − Bloque `if (existePrecompilador("PRJ_FUTURO")) show/hide #asignar_periodo`: en DESARROLLO está **comentado**, así que el botón "Asignar período" queda siempre visible (y se combina con el riesgo 1 de la sección 2) | ajena |
| + `if (!existePrecompilador("PRJ_SANTA_ROSA")) $("#CONTROL_FORM_112333125").hide();`. El control no existe en prod; es inocuo | ajena (precompilador) |

El change despliega solo FORM_SCRIPTS (proposal). Si el ONLOAD no se sube, en Plenitud queda el de prod, con el botón condicionado a `PRJ_FUTURO`.

## 4. Eventos de la grilla y de la columna 9 (`IMPORTE_A_PAGAR`)

| Evento | Estado | Detalle | Clasificación |
|---|---|---|---|
| Columna 9 BLUR (DES 34401→34762 / PROD 12691) | **igual** (131 chars) | `let i = event.data.row; console.log("row: ", i); actualizarImporteAPagar(i);` (con una línea comentada) | — |
| Columna 9 KEYUP (34400 / 12690) | igual (228) | Todo comentado | — |
| Columna 9 CHANGE (34402 / 12692) | igual (141) | Todo comentado | — |
| Columna 9 SELECCIONFILA 2010 (34403 / 12693) | igual (5.205, comparado completo) | Código heredado con funciones viejas, idéntico | — |
| **Columna 9 ONOBTENERVALOR 5000** (34404 / 12694) | **distinta** | PROD: `return formatearNumero(valor);` (30 chars). DES: `return (valor);` (15 chars) | importe numérico |
| Grilla ONPINTARCELDA 4000 (357823 / 128267) | distinta, **sin efecto** | Las dos versiones empiezan con `return valor;` en la primera línea, así que el resto es código muerto en ambas. DES reemplaza los `return formatearNumeroinicio(...)` por `return valor;` (dejándolos comentados), salvo `DIAS_COMI` | importe numérico (cosmético, inerte) |
| Grilla SELECCIONFILA / SELECCIONMULTIPLE (357822, 357824 / 128266, 128268) | igual | `SeleccionarGridSemiPago(row, checked);` / `SeleccionarTodoGridSemiPago(rows, checked);` | — |

**Ojo con ONOBTENERVALOR.** `formatearNumero` (apiJKMT) quita todos los `.` y cambia `,` por `.`:

- **Prod**: lo que el usuario tipea en formato argentino (`1.250,50`) llega como `"1250.50"` y `parseFloat` lo lee bien. Pero un punto usado como decimal (`1250.5`) se convierte en `12505`.
- **DESARROLLO**: el valor llega crudo. `1.250,50` → `parseFloat` = 1,25, que es el mismo síntoma del ticket.

El FORM_SCRIPTS de DESARROLLO funciona con cualquiera de las dos versiones de ONOBTENERVALOR, pero el resultado para el usuario depende de cuál quede y de cómo tipee. Hay que decidir explícitamente si se despliega o no, y probar los dos formatos de ingreso en `plenitud-test`.

## 5. Conclusión: diferencias ajenas que viajarían a Plenitud al subir el FORM_SCRIPTS de DESARROLLO

1. `asignarPeriodosPagos(codPeriodoPago)`: cambia la firma y la recarga posterior. Con el click de prod (sin argumento) y sin el control `SOLO_PERIODO_ASIG`, "Asignar período" enviaría un período vacío y fallaría al recargar. **Riesgo alto** si el botón está visible en Plenitud.
2. `cargarPagosMasivosFiltros`: filtros nuevos (período de pago, solo asignados, subcategoría por grilla, fecha de generación, concepto), `PERIODO_PAGO` en verde y `dsRecarGrid`. En prod faltan sus controles: se enviarían `FECHA_GEN="Invalid date"`, `INCONCEPTO=undefined` y `SOLO_PERIODO_ASIG=0`, que el SP no recibe. Riesgo bajo, a probar.
3. `generarFiltroPagoMasivo`: restaura `dtFechaPago` después de procesar (UX).
4. Bloques `PRJ_SANTA_ROSA` (WS `PROC_GET_PAGOS_MASIVOS_JK3SR` y `PROC_VALIDAR_PAGOS_MASIV_JK3_ST`, e `importePagar = SALDO`): inertes si Plenitud no tiene ese precompilador (no verificado).
5. Funciones nuevas `llenar_Subcategoria` y `GetFilaSelec`: no se llaman en prod, salvo `GetFilaSelec` desde el punto 2, que no se ejecuta porque falta `#checkporsubcategoria`.
6. Efecto visible del bloque "importe numérico": `txtImporteSeleccionado` pasa a mostrarse como `1250000.00` en lugar de `1.250.000,00`.

Si además se subieran el ONLOAD o los eventos de columna, se sumarían: `modoMultiseleccion` sobre una grilla inexistente, el botón "Asignar período" siempre visible (agrava el punto 1) y el ONOBTENERVALOR sin `formatearNumero` (ver sección 4).
