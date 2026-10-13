## 1. Preparación

- [x] 1.1 Con cada formulario abierto en DESARROLLO (`imputyfacturacion`, `consultageneralcliente`,
  `ConsultaMostradorServiciosSociales`), confirmar en la consola del navegador que
  `typeof formatearNumeroVisual === "function"` y que `D_CANT_DECIMALES` está definido; si falta en
  alguno, parar y consultar con el desarrollador (ver design.md — Risks)
  > 2026-10-09 (confirmado por el desarrollador en consola, los tres formularios):
  > `typeof formatearNumeroVisual === "function"` → `true`; `D_CANT_DECIMALES` → `2`.
- [x] 1.2 Identificar en la base DESARROLLO (solo lectura, `firebird-lectura`; tabla origen vía
  `extract_ddl` de `PROC_GET_SALDOS_A_FAVOR_PARAM`) tres clientes reales: sin saldo a favor, con un
  saldo a favor y con dos o más; anotar sus `COD_CLIENTE` y el total esperado para el testing
  > 2026-10-09 (`SALDOS_A_FAVOR`, `SALDO > 0`; vía `query_database`): sin saldo → 3384 (Petronila
  > Ozuna); un saldo → 3361 (70.100); dos saldos → 131637 (41.000 + 14.500 = 55.500). El SP tiene un
  > segundo parámetro `TRAER_SIN_SALDO` que el JS no envía (null → solo `SALDO > 0`).

## 2. JS de `validarSaldoFavorCliente()` (edición directa del evento existente)

- [x] 2.1 `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js`: reemplazar
  el callback de éxito por el bloque de design.md — Decision 1 (suma, guarda `total <= 0`,
  `formatearNumeroVisual()` + `D_CANT_DECIMALES`, `BSAlert`/`BSNotify` según versión), comentando el
  código anterior con fecha y #6242; verificar releyendo la función que no queden referencias a
  `resultados[0]` ni a `"$"`
- [x] 2.2 `JK3-ADA/Forms/1002011519-consultageneralcliente/eventos/1002011519-FORM_SCRIPTS.js`: mismo
  cambio (reemplaza `resultados[0].SALDO` por el total; el formato #6098 ya está); verificar igual
  que 2.1
- [x] 2.3 `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/eventos/1000010134-FORM_SCRIPTS.js`:
  mismo cambio (incorpora la guarda que hoy falta); verificar igual que 2.1
- [x] 2.4 `compilar_y_previsualizar` de cada uno de los tres formularios hasta `exitoso: true`, y en
  una lectura fresca de cada `form.html` buscar `validarSaldoFavorCliente` y confirmar que tiene el
  código nuevo
  > 2026-10-09: los tres compilaron con `exitoso: true`. `form.html` no embebe el JS de
  > `FORM_SCRIPTS`, así que se verificó en `PROCESOS_SISTEMAS_EVENTOS`: última versión con `#6242` y
  > el `reduce` (1111111704 mod. 757, 1002011519 mod. 439, 1000010134 mod. 472), sin truncar respecto
  > de la versión anterior. Los tres `.js` pasan `node --check`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Los tres formularios ya están en `playwright/formularios.json`: el smoke genérico los cubre,
  sin spec nuevo. Correr `npm test -- -g "imputyfacturacion"`, `npm test -- -g "consultageneralcliente"`
  y `npm test -- -g "ConsultaMostradorServiciosSociales"` y verificar que pasan sin errores de consola
  > 2026-10-09: con `-g` a secas la corrida aborta al cargar un spec ajeno
  > (`specs/visualizacion_datos_contratos_ss2.spec.js`: `loadConfig is not a function`). Se corrió
  > `npm test -- specs/_smoke.spec.js -g "<formulario>" --project=DESARROLLO`: 3/3 pasados, 0 fallas.

## 4. Testing con Claude in Chrome

- [x] 4.1 En cada formulario, cargar los tres clientes de 1.2 (en `imputyfacturacion` vía
  `getCliente()`, en `consultageneralcliente` vía `MostrarTablas()`, en
  `ConsultaMostradorServiciosSociales` vía el browser `CONSULTA_CO_TITULAR_FILTRO`) y verificar:
  sin saldo → sin aviso y sin error en consola; un saldo → aviso con ese monto; varios → aviso con la
  suma esperada, con el formato de la instalación y sin `"$"` fijo
  > 2026-10-09 (probado por el desarrollador en el navegador, sin Claude in Chrome): 3361 →
  > "El cliente tiene un saldo a favor de: $ 70.100,00" en los tres formularios; 131637 → "$ 55.500,00"
  > (suma de dos saldos) en los tres; 3384 → sin aviso y sin error en consola. El `$ ` sale de `D_PREFIJO`.
- [x] 4.2 En `imputyfacturacion`, con el cliente de varios saldos, seleccionar un saldo puntual e
  intentar pagar más que ese saldo (pero menos que el total): verificar que sigue apareciendo "El monto
  a pagar es superior al monto del saldo a favor seleccionado"
  > 2026-10-09: probado a mano por el desarrollador (cliente 131637, saldo de 14.500 vía "Cargar Pago a
  > cuenta"), resultado OK según su confirmación.

## 5. Verificación manual

- [x] 5.1 Confirmar con el desarrollador (captura o descripción explícita) que el aviso se ve como
  `BSAlert` en una instalación Bootstrap 4 y como `BSNotify` en Bootstrap 5, si DESARROLLO solo tiene
  una de las dos versiones (no automatizable desde una sola instancia)
  > 2026-10-09 (confirmado por el desarrollador): en DESARROLLO (Bootstrap 4) el aviso sale como
  > `BSAlert`. La rama `BSNotify` (Bootstrap 5) no se ejercitó por no haber una instancia BS5
  > disponible; usa el mismo texto y la misma variable `saldo`.
