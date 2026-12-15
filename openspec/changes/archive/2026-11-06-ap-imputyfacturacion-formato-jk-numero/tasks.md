# Tasks

Formulario: `JK3-ADA/Forms/1111111704-imputyfacturacion/`. Antes de empezar, leer su `AGENTS.md`.

## 1. Redondeo en el SP

- [x] 1.1 Extraer el estado actual de `PROC_CONSULTA_DEUDA_AGRUP_SEMI` con `extract_ddl` de `jk3-DESARROLLO` a
  `db-scripts/imputyfacturacion/rollback/<AAAAMMDD>-proc-consulta-deuda-agrup-semi-redondeo-rollback.sql`.
  Verificar: el archivo existe, compila como `CREATE OR ALTER` y no tiene `CANT_DEC`.
- [x] 1.2 Revisar `db-scripts/imputyfacturacion/pendientes/proc-consulta-deuda-agrup-semi-redondeo.sql` contra el
  rollback: las únicas diferencias deben ser `CANT_DEC` (declaración y lectura de `PROC_GET_FORMATO__MONEDA(NULL)`)
  y los `ROUND(..., :CANT_DEC)` del `FOR` final. Verificar con un diff.
- [x] 1.3 Aplicar el script en DESARROLLO dentro del flujo de `jkmate-apply` (confirmación explícita). Verificar:
  `SELECT FIRST 5 PUNITORIO, CALC_GASTOS, CAPITAL FROM PROC_CONSULTA_DEUDA_AGRUP_SEMI(<filtro con cuotas>, -1, -1,
  CURRENT_DATE, -1, 0)` devuelve valores con a lo sumo `CANT_DECIMALES` decimales.

## 2. Clases en `form.json`

- [x] 2.1 Con `modificar_columna_grilla`, poner `CLASE` = `jk_Numero` (en reemplazo de `ordenarnum` o de la
  `CLASE` vacía) en las columnas de `GRILLACUOTAS` `CONTROL_GRID_11096_4` (`TOTAL`), `_16` (`CANCELA`),
  `_11` (`DESCUENTO`), `_13` (`CALC_GASTOS`) y `_26` (`MONTO_MONEDA_ORIGINAL`). Conservar el resto de las
  propiedades: en `_16` y `_11`, `RESPONSIVE` `col-md-12 buscarnum_`. Confirmar que `_12` (`PUNITORIO`) ya tiene
  `jk_Numero`.
- [x] 2.2 Con `modificar_control`, poner `CLASE` = `jk_Moneda` (en reemplazo de `ordenarnum`) en `lblTotal`,
  `lblcancelar`, `lblPunitorios`, `lblValorGastoGral` y `lblValorDescuentoGral`, y agregarla en `txtPagoCuenta`.
  `pTotal` no se toca: es HTML embebido.
- [x] 2.3 Correr `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html`,
  buscando cada ID. Verificar: las 6 columnas tienen `jk_Numero`, los 6 controles tienen `jk_Moneda`, ninguno
  tiene las dos clases ni `ordenarnum`, y en `form.html` la clase figura en el tag de cada control.
- [x] 2.4 (agregada en la implementación, con ok del desarrollador, 2026-11-06) Con `modificar_columna_grilla`,
  poner `LONGITUD` = 18 en `CONTROL_GRID_11096_16` (`CANCELA`), `_11` (`DESCUENTO`) y `_13` (`CALC_GASTOS`): con
  `LONGITUD` 0 el input salía con `maxlength="0"` y no aceptaba lo tipeado. Compilar y verificar en el navegador
  que el input tiene `maxlength="18"` y acepta el valor.
- [x] 2.5 (agregada en la implementación, 2026-11-06) `modificar_columna_grilla` sobrescribió `POSICION` con
  `ordenColumna` en las columnas tocadas en 2.1/2.4, y `CANCELA` quedó al final de la grilla. Se restauraron las
  posiciones originales pasando `POSICION` explícito: `_4` 3, `_16` 4, `_11` 10, `_13` 12, `_26` 50. Verificado en
  el navegador: Cancela vuelve a estar al lado de Total.

## 3. Eventos de `GRILLACUOTAS`

Cada `.js` se escribe completo y se relee en frío contra el original (regla "Escritura sobre el VFS" de `CLAUDE.md`).

- [x] 3.1 `eventos/1111111704-11096-GRILLACUOTAS_ONPINTARCELDA.js`: sacar las ramas de `TOTAL`, `CANCELA`,
  `DESCUENTO`, `PUNITORIO` y `GASTOS` con `formatearNumeroinicio`. Conservar las ramas de fechas y el
  `return valor;` final. Verificar: no queda `formatearNumeroinicio` en el archivo.
- [x] 3.2 `CONTROL_GRID_11096_11_ONOBTENERVALOR.js`, `_12_ONOBTENERVALOR.js` y `_16_ONOBTENERVALOR.js`: devolver
  `parseFloat(valor)`, o 0 si no es numérico. Verificar: no queda `formatearNumero`, y `_12` ya no devuelve
  `valor` crudo.
- [x] 3.3 `CONTROL_GRID_11096_11_KEYUP.js` y `_16_KEYUP.js`: dejar solo `if (event.keyCode === 13)
  validarDatos(event["data"].row, <0|1>);`, conservando el segundo argumento de cada uno. Verificar: no queda
  `SeparadordeMiles` ni la rama de la tecla 110.
- [x] 3.4 `CONTROL_GRID_11096_11_KEYPRESS.js` y `_16_KEYPRESS.js`: `return true;`, sin `validaNumericos`.
  Verificar por relectura.

## 4. `FORM_SCRIPTS` y otros eventos

- [x] 4.1 `validarDatos`: reemplazar `parseFloat(formatearNumero(X.val()))` por `parseFloat(X.val())` en
  `CANCELA`, `DESCUENTO`, `PUNITORIO` y `CALC_GASTOS`. En la rama PRJ_ODONTOS, comparar
  `parseInt(fila.CAPITAL) > parseInt(Number(fila.CANCELA))`. Comentar las líneas viejas con fecha. Verificar:
  `formatearNumero(` no aparece fuera de comentarios.
- [x] 4.2 `SumaTatal`: sacar `formatearNumeroinicio` (líneas 1015–1018) y escribir los totales como número con
  `.val()`. Verificar: `formatearNumeroinicio` no aparece fuera de comentarios en `FORM_SCRIPTS.js`.
- [x] 4.3 `CheckSel_CheckedChanged` (1862 y 1873) y `SeleccionarPago` (862 y 869): pasar cada término de la suma
  de `CANCELA` por `Number(...)`. Verificar por relectura.
- [x] 4.4 `eventos/1111111704-111747416-BTNPAGOCUENTA_CLICK.js`: `$("#txtPagoCuenta").val(Number(SALDO_A_FAVOR))`.
  Verificar por relectura.
- [x] 4.5 `eventos/1111111704-111122897-GRDDEVENGAMIENTO_ONPINTARCELDA.js` y `...-7-GRDDEVENGAMIENTO_ONPINTARCELDA.js`
  (excepción provisoria, decisión 6 del design): reemplazar `formatearNumeroinicio(valor.toFixed())` por
  `formatearNumeroVisualSinMoneda(valor.toFixed(D_CANT_DECIMALES))`, con el comentario
  `// Workaround temporal - <fecha> - pasar el pie de totales a un esquema por clase (jk_Numero)`. Verificar:
  quedan los 5 reemplazos con su comentario.
- [x] 4.6 Correr `compilar_y_previsualizar` (`exitoso: true`). Verificar: en `eventos/*.js` no quedan
  `formatearNumeroinicio`, `formatearNumero(`, `SeparadordeMiles` ni `validaNumericos` fuera de comentarios
  (búsqueda de texto). Solo puede quedar `formatearNumeroVisual*`, en 4.5 y en el mensaje de saldo a favor de la
  línea 1346.

## 5. Verificación de integración

- [x] 5.1 Testing automatizado (Playwright): `imputyfacturacion` ya está en `playwright/formularios.json`, así que
  lo cubre el smoke genérico, sin spec nuevo. Correr `npm test -- -g "imputyfacturacion"` y verificar que pasa.
- [x] 5.2 Testing con Claude in Chrome, contra una instancia con PRJ_TEPIC (si DESARROLLO no lo tiene, pedir al
  desarrollador la instancia):
  - Cargar un cliente con cuotas con moratorio y alternar 3 veces la selección de una cuota. Verificar que
    `typeof FuncionesGrillas.fila('GRILLACUOTAS', i).PUNITORIO === 'number'` y que `CANCELA` y `lblTotal` no
    cambian ni muestran `NaN` (escenarios "Deseleccionar y volver a seleccionar..." e "Interés prorrateado en
    PRJ_TEPIC").
  - Tipear `150,75` en Moratorio + Enter y verificar `PUNITORIO` 150.75 (escenario "Editar el moratorio con
    decimales").
  - Resultado (2026-11-06, DESARROLLO con PRJ_TEPIC agregado a pedido del desarrollador): cliente 46451, cuota 2
    del crédito 26091 con descuento TEPIC 104.060,40. `CANCELA` 1.977.147,62 en las 3 selecciones; editar
    Descuento (50000,5), Moratorio (200,25) y Cancela (1000000,75) guarda el número tipeado. Moratorio probado
    con valores cargados por JS (cliente 44890), porque DESARROLLO no tiene cuotas con moratorio.
  - Datos de prueba: `TABLA_PRECOMPILADORES.PRECOMPILADOR = 'PRJ_TEPIC'` en DESARROLLO (quitado el 2026-11-06).
  - Además, verificado en Tepic producción (cliente 123520, punto decimal): sumas con moratorio y descuento TEPIC
    correctas y estables, formato de la instalación en grilla y pie. Sin registrar pagos.
- [x] 5.3 Verificación manual (visual, con confirmación del desarrollador, preferentemente con captura): el pie
  de totales (`lblTotal`, `lblPunitorios`, etc.) muestra el prefijo de la moneda y el formato de la instalación,
  y la grilla muestra los importes alineados a la derecha con separador de miles.

## Workflow follow-up

- Deuda anotada (decisión 6 del design): pasar el pie de totales de `GRDDEVENGAMIENTO` a un esquema por clase y
  quitar `formatearNumeroVisualSinMoneda` de esos dos eventos.
- Archivar con `jkmate-archive` una vez verificado.
