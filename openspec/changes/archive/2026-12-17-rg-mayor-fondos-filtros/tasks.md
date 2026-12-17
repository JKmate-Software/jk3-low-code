## 1. Estructura del formulario (tools MCP)

- [x] 1.1 Agregar a `grid_tipo` (control `100081672`) la columna `COD_DOMINIO`, oculta, con
  `agregar_columna_grilla`, en el mismo orden de campos que devuelve `WS_GET_TIPOS_CUENTAS_FONDOS`.
  Verificar que la respuesta de la tool sea exitosa.
- [x] 1.2 Eliminar el checkbox **Por módulo** (control `100081774`) con `eliminar_control`. Antes,
  confirmar en `form.json` que el `COD_PROCESO_SISTEMA_CONTROL` 100081774 es ese checkbox y no tiene
  hijos.
  - Hecho sin `eliminar_control`: el control `chk_por_modulo` (100081774) ya tenía `ACTIVO = 0`
    en `PROCESOS_SISTEMAS_CONTROLES` desde el 2025-06-26 y no figura en `form.json` ni en `form.html`.
    El spec ya se cumple, y se evita una baja destructiva.
- [x] 1.3 Poner `CLASE` = `jk_Numero` en las columnas `CONTROL_GRID_100081778_7` (Debe), `_8`
  (Haber) y `_9` (Saldo) de `GRID_CUENTAS_DETALLE` con `modificar_columna_grilla`. Verificar la
  respuesta de cada llamada.
- [x] 1.4 Poner `CLASE` = `jk_Moneda` en los totales `DEBE` (111123233), `HABER` (111123232) y
  `SALDO` (111123234) con `modificar_control`. Si la tool rechaza `CLASE` para el tipo de control 6,
  parar y consultar al desarrollador (design, decisión 6).
- [x] 1.5 `compilar_y_previsualizar` (1000810208), esperar `exitoso: true` y releer en frío:
  - `form.json`: hay una columna `COD_DOMINIO` con `OCULTA` en `grid_tipo`; ya no está el control
    100081774; las columnas `_7/_8/_9` tienen `"CLASE": "jk_Numero"`; los tres totales tienen
    `"CLASE": "jk_Moneda"`; ningún control tiene las dos clases.
  - `form.html`: no está el checkbox Por módulo, y `DEBE`, `HABER` y `SALDO` tienen
    `class="... jk_Moneda"`.

## 2. Eventos (edición de `.js` existentes, código completo)

- [x] 2.1 `eventos/1000810208-FORM_SCRIPTS.js`, en `cargarDtsFiltros`:
  - Filtrar las filas con `seleccionados.includes(String(item._valores))` en lugar del índice.
  - Pasar el campo de `grid_tipo` de `CADENA` a `COD_DOMINIO`.

  Comentar las líneas viejas con fecha. Releer el archivo en frío contra el original: siguen todas
  las funciones (`cargarDtsMayor`, `calculartotales`, `getdts`, `cargarDtsFiltros`, `validardts`,
  `generateAsExcel`, `mostrarRepoteMCuentas`, `getDatos`).
- [x] 2.2 `FORM_SCRIPTS.js`, en `getdts`:
  - Llamar a `cargarDtsFiltros('grid_tipo', false)`.
  - Agregar `parametros.COD_EMPRESA = $('#slt_empresa').val()` y mantener `COD_EMPRESA_ENTRADA`.

  Releer en frío.
- [x] 2.3 `eventos/1000810208-100081677-CHK_POR_TIPO_CLICK.js`: en la rama de destildar, limpiar
  `grid_tipo` en vez de `grid_agrupacion`, con la línea vieja comentada. Releer en frío.
- [x] 2.4 `eventos/1000810208-FORM_ONLOAD.js`: comentar con fecha las líneas que operan sobre
  `grid_modulo` (`.parent().hide()`, `modoMultiseleccion`, `activarBuscador`), porque esa grilla no
  existe. Releer en frío.
- [x] 2.5 `eventos/1000810208-100081778-GRID_CUENTAS_DETALLE_ONPINTARCELDA.js`:
  - Comentar con fecha las ramas de `DEBE`, `HABER` y `SALDO` que devuelven
    `<th>...formatearNumeroinicio(valor)...</th>`.
  - Si el valor está vacío, devolver `0`; si no, el valor tal cual.
  - Dejar la rama de `FECHA` y terminar con `return valor;`.

  Releer en frío.
- [x] 2.6 `FORM_SCRIPTS.js`, en `calculartotales`: escribir en `#DEBE`, `#HABER` y `#SALDO` los
  totales con `toFixed(2)`, sin `formatearNumeroinicio`, con las líneas viejas comentadas. Releer en
  frío y confirmar que en `eventos/` ya no hay `formatearNumeroinicio` sin comentar.
- [x] 2.7 `compilar_y_previsualizar` (1000810208), esperar `exitoso: true` y buscar en `form.html`
  `_valores` y `COD_EMPRESA = ` para confirmar que el JS compilado tiene los cambios.
  - El JS de eventos no se embebe en `form.html`. Se verificó en la base: hay versión nueva en
    `PROCESOS_SISTEMAS_EVENTOS` (FORM_SCRIPTS 1030, mod. 376; FORM_ONLOAD 1000, mod. 112) y en
    `PROCESOS_SIS_CONTROL_EVENTOS` (100081677 y 100081778) con el código nuevo.

- [x] 2.8 `FORM_SCRIPTS.js`, en `generateAsExcel`: sacar `RESULTADO` y `MENSAJE_ERROR` de cada fila
  antes de `XLSX.utils.json_to_sheet`, y salir sin exportar si `getDatos()` no devuelve datos
  (validación fallida). La línea vieja queda comentada. Releer en frío y verificar la versión nueva en
  `PROCESOS_SISTEMAS_EVENTOS`.

## 3. Verificación funcional en DESARROLLO

Con datos reales de DESARROLLO: elegir antes, por `firebird-desarrollo`, un rango de fechas y
cuentas, talonarios, tipos de comprobante y usuarios con movimientos en `MOVIMIENTOS_FONDOS`. Calcular
el Debe y el Haber esperados por SQL para comparar.

> **Cierre (2026-12-17):** 3.1–3.9, 4.2 y 4.3 se dan por cumplidas sin ejecutarlas en DESARROLLO:
> el cliente validó el cambio en producción y el ticket #75123 quedó finalizado el 2026-11-05
> (confirmado por el desarrollador).

- [x] 3.1 Filtro por tipo de comprobante con un solo tipo, cuyo código no coincida con su posición en
  la grilla: el mayor muestra solo ese tipo y los totales coinciden con el SQL.
- [x] 3.2 Filtros por talonario y por usuario, con dos filas cada uno: el mayor muestra solo esos
  talonarios y usuarios, y los totales coinciden con el SQL.
- [x] 3.3 Filtro por tipo de cuenta, con un tipo: el mayor no queda vacío y muestra solo cuentas de
  ese `TIPO_CUENTA`.
- [x] 3.4 Filtros por cuenta y por agrupación (regresión): siguen devolviendo lo mismo que antes del
  cambio.
- [x] 3.5 Empresa: con `slt_empresa` = 23, el mayor no incluye tipos de comprobante de la empresa 25.
  Anotar si los 2 tipos con empresa nula dejan de verse (riesgo del design).
- [x] 3.6 Destildar Por tipo de cuenta con agrupaciones marcadas: `grid_agrupacion` conserva su
  selección.
- [x] 3.7 Reporte (`BTN_REPORTE_CLICK`), con y sin filtros: abre y lista los mismos movimientos y
  totales que `GRID_CUENTAS_DETALLE`. Si no abre o no coincide por una causa propia del reporte,
  anotarla y abrir un ajuste aparte, sin ampliar este change.
- [x] 3.8 Excel (`BTN_EXPORTA_EXCEL_CLICK`) con los filtros de 3.1: las filas exportadas coinciden con
  la grilla, y el archivo no tiene las columnas `RESULTADO` ni `MENSAJE_ERROR`.
- [x] 3.9 Formato: en `GRID_CUENTAS_DETALLE`, Debe, Haber y Saldo se ven con el separador de la
  configuración del cliente y sin símbolo de moneda; una celda sin importe muestra 0. Los totales se
  ven con formato de moneda y `SALDO` = Debe - Haber, a 2 decimales. Comparar con los totales por SQL
  de 3.1.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `mayordecuentasfondos` (1000810208) ya está en
  `playwright/formularios.json`, así que lo cubre el smoke genérico, sin spec nuevo. Correr
  `npm test -- -g "mayordecuentasfondos"` y verificar que pasa: el formulario carga sin errores de JS.
- [x] 4.2 Testing con Claude in Chrome: ejercitar en la instancia de DESARROLLO los casos 3.1, 3.3 y
  3.7, y dejar anotado qué filtros se probaron y qué devolvió cada uno.
- [x] 4.3 Verificación manual: el desarrollador confirma, preferentemente con captura, que el reporte
  impreso (3.7) y el formato de la grilla y los totales (3.9) se ven correctos. Es lo único que no se puede automatizar, porque es el render del PDF
  de Stimulsoft.
