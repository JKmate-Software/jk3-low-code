# Tasks

## 1. Base de datos

Scripts en `db-scripts/pagoaproveedores/pendientes/`. `jkmate-apply` los aplica en orden, con la
confirmación explícita del programador.

- [x] 1.1 Extraer el DDL actual de `PROC_PAGOS_PROVEEDORES` y de `PROC_GET_SEMI_PAGO_X_FILTRO` a
      `db-scripts/pagoaproveedores/rollback/01-PROC_PAGOS_PROVEEDORES-rollback.sql` y
      `02-PROC_GET_SEMI_PAGO_X_FILTRO-rollback.sql` (`extract_ddl` de `jk3-DESARROLLO` envuelto en `SET TERM`).
      Verificar que cada pendiente difiera de su respaldo solo en los bloques "ticket 74481".
- [x] 1.2 `01-PROC_PAGOS_PROVEEDORES.sql`. Verificar que, con un proveedor de prueba que tenga una
      factura en USD (cotización 7.000) y una en Gs, `SEMI_PAGOS_PROVEEDORES.COEF_DIF_COTIZACION`
      quede en cotización del día / 7.000 para la de USD y en 1 para la de Gs. Agregar también una
      factura en Gs con cotización 7.200 y verificar que dé 1.
      _Verificado 2026-11-10 con el proveedor 1073744598 (filtro 171, USD hoy 6.830): USD a
      6.283,06 → 1,08705; USD a 6.928,1 → 0,98584; Gs → 1. DESARROLLO no tiene facturas en Gs con
      cotización > 1. Queda pendiente el caso "Gs con 7.200". Recomendación: darlo por cubierto,
      porque `DATOS_MONEDA` da 1 para Gs y la guarda devuelve 1 sea cual sea la cotización de la
      factura (probado con las 9 cuotas en Gs del filtro 171). 2026-11-11: el desarrollador lo da
      por cubierto._
- [x] 1.3 `02-PROC_GET_SEMI_PAGO_X_FILTRO.sql`. Sobre el filtro de 1.2, verificar que
      `DIFERENCIA_COTIZACION` sea 0 con `MONTO_PAGADO` = 0, y que después de un
      `PROC_UPD_PAGOS_PROVEEDORES` con 7.000.000 (USD 1.000 a 7.000, día a 7.100) sea 100.000.
- [x] 1.4 `03-PROC_GET_DIF_COTIZ_PAGO_PROV.sql`. Verificar estos tres casos:
      - con la cuota de 1.3 pagada: `DIFERENCIA_COTIZACION` = 100.000, `ES_DEBE` = 1 y la cuenta
        con `ES_DIF_COTIZACION_DEBE`;
      - con una empresa sin cuenta de diferencia: `RESULTADO` = 0 y un mensaje que nombra
        `ES_DIF_COTIZACION_DEBE`;
      - sin cuotas en moneda extranjera: diferencia 0, `RESULTADO` = 1 y `COD_CUENTA` nulo.

## 2. Webservice

- [x] 2.1 `crear_webservice_desde_procedure` con `PROC_GET_DIF_COTIZ_PAGO_PROV`, linkeado a
      `1111210176-pagoaproveedores`. Verificar que figure en `dependencias/dependencias.json` y,
      con `consultar_parametros_webservice`, que los parámetros sean `P_COD_FILTRO` y
      `P_COD_EMPRESA`.

## 3. JS del formulario (`eventos/1111210176-FORM_SCRIPTS.js`)

Editar el `.js` con el código completo y releerlo en frío contra el original (regla de escritura
sobre el VFS).

- [x] 3.1 En `cargarSemiPagoProveedorXFiltro()`, quitar el cálculo de `DIFERENCIA_COTIZACION`, el
      armado de `pSemiCoef` y la llamada a `PROC_GET_CUENTA_FONDO_DIF` por fila. Dejar el formateo
      de `COEF_DIF_COTIZACION`. Comentar el código viejo con fecha, sin firma. Verificar en la vista
      previa que la grilla cargue con diferencia 0 en las filas no tildadas.
      _2026-11-11 (Chrome, DESARROLLO, proveedor 1073744598): 67 filas, todas con diferencia 0._
- [x] 3.2 Agregar `refrescarDiferenciaCotizacion(row)`: llama a `PROC_GET_SEMI_PAGO_X_FILTRO` con
      `COD_FILTRO`/`COD_CREDITO_IN`/`CUOTA_IN`/`PAGO_IN` de la fila, asigna
      `DIFERENCIA_COTIZACION` y recarga la grilla. Llamarla en `SeleccionarGridCredito()`, después
      de `PROC_UPD_PAGOS_PROVEEDORES`, y en `actualizarMontoPagado()`, en el callback de éxito.
      Verificar en DESARROLLO: tildar → 100.000; editar a la mitad → 50.000; destildar → 0.
      _2026-11-11: cuota de 4.197.084 en USD a 6.283,06 (día 6.830): tildar → 365.355,91; editar a
      2.098.542 → 182.677,96; destildar → 0._
- [x] 3.3 En `ContinuaRegistrarPagoProveedor()`, antes de armar las cuentas, llamar a
      `PROC_GET_DIF_COTIZ_PAGO_PROV(datosPagos.codFiltroSemiPago, codEmpresa)`. Si `RESULTADO` es 0
      o la respuesta viene vacía, mostrar `BSAlert(MENSAJE_ERROR)` y `return false`. Con la
      diferencia, armar `movFondo.Total` y `cuentaDiferencia` fuera de los precompiladores (D4.2).
      Verificar que el pago con una empresa sin cuenta de diferencia muestre el error y no abra el
      modal de movimiento.
      _2026-11-11: con la empresa de la fila cambiada a 25 (solo en el navegador) se muestra el
      mensaje del SP (`ES_DIF_COTIZACION_DEBE`), devuelve `false` y no abre `MODAL_MOV_FONDOS`._
- [x] 3.4 En la rama no FUTURO: dejar la cuenta del proveedor en `totalGeneral`, insertar
      `cuentaDiferencia` cuando la diferencia no sea 0, y quitar el `if (PRJ_PARAGUAY)` del total y
      el armado viejo de `codCuentaDiferencia`. Verificar con `console.log("movFondo")` que el
      escenario "Pago con diferencia positiva sin PRJ_FUTURO" del spec dé esos importes y cuentas.
      _2026-11-11: DESARROLLO tiene `PRJ_FUTURO`, así que la rama se forzó en el navegador
      (`existePrecompilador('PRJ_FUTURO')` → false, sin abrir el modal). Con 2.098.542 y diferencia
      +182.677,96: `Total` 2.281.219,96; proveedor al debe 2.098.542; cuenta 1073742463 al debe
      182.677,96. La línea de retención con importe 0 y sin cuenta ya se agregaba antes._
- [x] 3.5 En la rama FUTURO: `movFondo.cuentasExternas = [cuentaDiferencia]` cuando la diferencia
      no sea 0, y `SALDO_DEBE` sin cambios. Probar en `movimientosfondos` con diferencia negativa
      (debe vacío → la fila del proveedor propone `SALDO_DEBE`) y con diferencia positiva (debe con
      la línea de diferencia → revisar qué importe propone la fila manual del proveedor). Si propone
      mal, documentarlo en este task y avisar al desarrollador. No se modifica `movimientosfondos`.
      _2026-11-11 (sin grabar ningún movimiento):_
      - _Negativa (−884.371,51 sobre 62.456.822): el debe arranca con PROVEEDORES por 62.456.822
        (`SALDO_DEBE`); el haber, con "GANANCIA POR DIFERENCIA DE CAMBIO" por 884.371,51, de solo
        lectura; `#SALDO` 61.572.450,49 para el banco. OK._
      - _Positiva (neto +2.402.737,92 sobre 100.218.013, en la prueba de 4.1): el debe arranca con
        "PERDIDA POR DIFERENCIA DE CAMBIO" por 2.402.737,92, de solo lectura. Al cargar a mano la
        cuenta PROVEEDORES como segunda fila, `asignarCuentaFila` propone `movFondo.Total` menos las
        otras filas = 100.218.013. OK: no hace falta tocar el change. Una lectura anterior que daba
        −182.677 se descartó; esa fórmula solo pisa `UNIDADES` antes de recalcular el importe._
- [x] 3.6 `compilar_y_previsualizar` (esperar `exitoso: true`) y, después, releer en frío
      `form.html` para confirmar que el JS nuevo esté incluido (buscar
      `PROC_GET_DIF_COTIZ_PAGO_PROV`).
      _2026-11-10: compilación OK. `form.html` no embebe `FORM_SCRIPTS` (tampoco tenía el código
      viejo), así que se verificó en `PROCESOS_SISTEMAS_EVENTOS`: la última versión
      (`COD_MODIFICACION` 351) contiene `PROC_GET_DIF_COTIZ_PAGO_PROV` y
      `refrescarDiferenciaCotizacion`, y tiene la misma longitud que el `.js` (44.850 caracteres)._

## 4. Verificación integral (DESARROLLO)

- [x] 4.1 Con dos facturas en USD de diferencia +100.000 y −30.000, pagar las dos. Verificar que el
      movimiento grabado tenga la cuenta del proveedor al debe por el total, la cuenta
      `ES_DIF_COTIZACION_DEBE` al debe por 70.000 y el banco por total + 70.000, y que cuadre.
      _2026-11-11 (Chrome, FUTURO): se pagaron la cuota 1 del crédito 29014 (−884.371,51) y la
      cuota 1 del crédito 30210 (+3.287.109,43). Movimiento 1075051915, `TOTAL` 102.620.750,92:
      PERDIDA POR DIFERENCIA DE CAMBIO al debe por 2.402.737,92; PROVEEDORES (1095) al debe por
      100.218.013; CAJA TRANSITORIA al haber por 102.620.750,92. Cuadra, y las dos cuotas quedaron
      con `FECHA_PAGO` 2026-11-11._
- [x] 4.2 No regresión: un pago solo de facturas en Gs arma el mismo movimiento que antes, sin línea
      de diferencia y con el mismo total.
      _2026-11-11: cuota 1 del crédito 17625 (Gs, 57.286.000): `cuentasExternas` vacío, `Total` =
      `SALDO_DEBE` = 57.286.000, debe con PROVEEDORES por 57.286.000. Igual que antes; no se grabó._
- [x] 4.3 No regresión de retenciones (PY): un pago con retención IVA sigue agregando su línea al
      haber, con la misma cuenta y el mismo importe que antes.
      _2026-11-11: no se puede probar en DESARROLLO. La instancia tiene `PRJ_FUTURO`, y en esa
      rama la retención nunca se agrega. El bloque de la retención no cambió (comparado contra el
      original), y con la rama no FUTURO forzada en el navegador la línea sigue saliendo igual
      (importe 0: el proveedor de prueba no tiene retención). Falta probarla en una base PY sin
      `PRJ_FUTURO` y con un proveedor con retención IVA. 2026-11-11: el desarrollador la marca como
      "no aplica aquí"._

## 5. Testing automatizado (Playwright)

- [x] 5.1 `pagoaproveedores` ya está en `playwright/formularios.json`, así que lo cubre el smoke
      genérico y no hay spec nuevo. Correr `npm test -- -g "pagoaproveedores"` (toolchain aparte,
      ver `playwright/README.md`) y verificar que pase.
      _2026-11-11: `npm test -- -g "pagoaproveedores" --project=DESARROLLO` desde la carpeta real
      del repo: 1 pasado, 0 fallas._

## 6. Verificación manual

- [x] 6.1 Revisar en `movimientosfondos` (FUTURO, diferencia positiva y negativa) cómo se ven las
      grillas de debe y haber al abrir el movimiento: la línea de diferencia tiene que ser de solo
      lectura y la carga manual de la cuenta del proveedor tiene que funcionar. Necesita
      confirmación del desarrollador, con captura.
      _2026-11-11: el desarrollador lo confirmó con una captura. Diferencia negativa: PROVEEDORES al
      debe por 61.332.010 y "GANANCIA POR DIFERENCIA DE CAMBIO" al haber por 57.290,39, de solo
      lectura. Diferencia positiva: verificada en 4.1._
