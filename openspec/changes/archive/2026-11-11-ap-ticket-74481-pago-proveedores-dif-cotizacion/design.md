# Design

## Context

El motivo está en proposal.md, sección Why. Así funciona hoy el pago en `pagoaproveedores`:

- `cargarPagoProveedores()` llama a `PROC_PAGOS_PROVEEDORES`, que vuelca las cuotas impagas a
  `SEMI_PAGOS_PROVEEDORES`, con `COTIZACION_COMPROBANTE`, `COTIZACION_PAGO` y `COEF_DIF_COTIZACION`.
  Después `cargarSemiPagoProveedorXFiltro()` lee `PROC_GET_SEMI_PAGO_X_FILTRO`, que devuelve
  `DIFERENCIA_COTIZACION = 0`.
- El JS calcula la diferencia por fila sobre `MONTO_CUOTA` y llama a `PROC_GET_CUENTA_FONDO_DIF` una
  vez por fila. Ese SP hace un `SELECT … INTO` sin `FIRST 1`, que falla si hay más de una cuenta.
- Al tildar o editar una fila, `PROC_UPD_PAGOS_PROVEEDORES` actualiza `SEMI.MONTO_PAGADO`, y el total
  del pago (`PROC_GET_TOTAL_SEMI_PAGOS_PROV`) suma ese campo. `MONTO_PAGADO` es el importe bruto que
  se cancela de la deuda: las retenciones salen aparte, como líneas al haber.
- En `ContinuaRegistrarPagoProveedor()`, todo el bloque de cuentas externas (proveedor, diferencia,
  retención IVA) está dentro de `if (!existePrecompilador("PRJ_FUTURO"))`. FUTURO usa
  `movFondo.SALDO_DEBE = totalGeneral` y carga las cuentas a mano en `movimientosfondos`.
- En `movimientosfondos` (1002011621), `SALDO_DEBE` solo propone el importe de la primera fila
  cuando la grilla del debe está vacía (`asignarCuentaFila`). Las filas siguientes toman el saldo
  pendiente (`#SALDO`). Las `cuentasExternas` se cargan en las grillas cuando se elige el tipo de
  comprobante.

## Goals / Non-Goals

**Goals:**
- Una sola fórmula de diferencia en la BD (BD-01), que usan tanto la grilla como el total.
- El mismo comportamiento contable para todos los clientes. FUTURO conserva su forma manual de
  cargar la cuenta del proveedor.

**Non-Goals:**
- Cambiar retenciones, la rama de retención IVA de PY o el pago masivo.
- Borrar `PROC_GET_CUENTA_FONDO_DIF` o su webservice: queda sin uso desde este formulario.

## Decisions

### D1. La diferencia por cuota se calcula en `PROC_GET_SEMI_PAGO_X_FILTRO`
`DIFERENCIA_COTIZACION = ROUND(MONTO_PAGADO × (COEF − 1), DECIM_COMP)`. Equivale al cálculo de
Delphi `AsignarValores`: (saldo × coef − saldo) × pagado / saldo. El formulario la vuelve a pedir
para la fila con el mismo SP y los filtros `COD_CREDITO_IN`/`CUOTA_IN`/`PAGO_IN`, que ya usa en
`actualizarMontoPagado`, después de cada `PROC_UPD_PAGOS_PROVEEDORES`.

- *Alternativa descartada:* seguir calculando en JS y solo corregir la base. Viola BD-01 y obliga a
  repetir la fórmula para el total.

### D2. Total y cuenta en un SP nuevo, `PROC_GET_DIF_COTIZ_PAGO_PROV`
Suma el `DIFERENCIA_COTIZACION` de `PROC_GET_SEMI_PAGO_X_FILTRO` (la misma fuente que la grilla),
elige la cuenta por el signo de la suma con `FIRST 1 … ORDER BY COD_CUENTA` y devuelve el contrato
`RESULTADO`/`MENSAJE_ERROR`.

- *Alternativa descartada:* corregir `PROC_GET_CUENTA_FONDO_DIF`. Sigue siendo una llamada por fila,
  no suma y no da error.

### D3. Guarda del coeficiente en `PROC_PAGOS_PROVEEDORES`
El coeficiente vale 1 si la cotización del comprobante o la del día del pago es nula o ≤ 1. Así se
neutralizan los comprobantes inconsistentes (Gs con cotización > 1, USD con cotización 1) sin tocar
los datos. Se eligió esta condición, y no "moneda = local", porque `DATOS_MONEDA` = 1 ya identifica
la moneda local y no depende de códigos fijos.

### D4. JS de `ContinuaRegistrarPagoProveedor()`
1. Después de resolver `codEmpresa`, llamar a `PROC_GET_DIF_COTIZ_PAGO_PROV(codFiltroSemiPago,
   codEmpresa)`. Si `RESULTADO` = 0, mostrar `BSAlert(MENSAJE_ERROR)` y `return false`.
2. Fuera de cualquier precompilador: `movFondo.Total = dif > 0 ? totalGeneral + dif : totalGeneral`.
   Se arma `cuentaDiferencia` (solo lectura, no se borra, `EsDebe = ES_DEBE = 1`,
   `Importe = Math.abs(dif)`, `CodCuenta = COD_CUENTA`).
3. Rama no FUTURO: la cuenta del proveedor queda al debe por `totalGeneral`. Es equivalente al
   `Total − dif` actual de PY, que ahora vale para todos. Después va `cuentaDiferencia` y después la
   retención, como hoy. Se eliminan el `if (PRJ_PARAGUAY)` del total y el cálculo por fila.
4. Rama FUTURO: `SALDO_DEBE = totalGeneral`, como hoy, y `cuentasExternas = [cuentaDiferencia]`.
   - Con diferencia negativa, la grilla del debe queda vacía, la primera fila toma `SALDO_DEBE` y el
     haber lleva la ganancia más el banco.
   - Con diferencia positiva, el debe arranca con la línea de diferencia y la fila del proveedor
     toma el saldo pendiente. Esto hay que verificarlo en la task 3.5.
5. En `cargarSemiPagoProveedorXFiltro()` se va el loop de `PROC_GET_CUENTA_FONDO_DIF` y el cálculo de
   `DIFERENCIA_COTIZACION`. Se mantiene el formateo de `COEF_DIF_COTIZACION`, que no forma parte de
   este cambio.

## Risks / Trade-offs

- **FUTURO con diferencia positiva:** el importe que `movimientosfondos` propone para la fila manual
  del proveedor depende del signo de `#SALDO`. → Mitigación: lo verifica la task 3.5. Si propone mal
  el importe, el operador lo corrige a mano (es una fila editable) y se documenta. No se toca
  `movimientosfondos`.
- **`DECIM_COMP` sin configurar (FUTURO)** redondea la diferencia a 2 decimales en Gs. El
  `Math.trunc` actual del JS la truncaba a entero. → Mitigación: es configuración (`DECIM_COMP = 0`),
  la misma que usa el change hermano.
- **Llamadas extra:** se agrega una llamada a `PROC_GET_SEMI_PAGO_X_FILTRO` por cada tildado o
  edición, y se sacan N llamadas a `PROC_GET_CUENTA_FONDO_DIF` al cargar. El balance es neutro o
  mejor.
- **`abm/no_usar_pago_proveedores`** también consume `PROC_PAGOS_PROVEEDORES`. → Mitigación: misma
  firma, y solo cambia el coeficiente en casos que hoy ya están mal.

## Migration Plan

1. Extraer el rollback de `PROC_PAGOS_PROVEEDORES` y de `PROC_GET_SEMI_PAGO_X_FILTRO`.
2. Aplicar los scripts 01 → 02 → 03.
3. Crear el webservice, ajustar el JS y compilar.

Rollback: reaplicar los dos `rollback/…` y revertir el JS (la versión anterior queda en
`PROCESOS_SISTEMAS_EVENTOS` con `COD_MODIFICACION` previo).
