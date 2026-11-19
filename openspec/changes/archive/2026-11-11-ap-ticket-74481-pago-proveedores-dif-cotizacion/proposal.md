**Ticket JKmate:** #74481 -- FACTURA PROVEEDOR WEB EN DOLARES

# Proposal

## Why

Cuando se paga una factura de proveedor en moneda extranjera, la deuda en moneda local tiene que
ajustarse a la cotización del día del pago. La diferencia contra la cotización de la factura va a la
cuenta de fondos de diferencia de cotización, como en Delphi (`TFormPagoProveedores.btnGrabarClick`).

El formulario web `abm/pagoaproveedores` ya tiene parte de esa lógica, pero:

- todo el bloque está dentro de `if (!existePrecompilador("PRJ_FUTURO"))`, así que para FUTURO S.A.,
  el cliente del ticket #74481, nunca se aplica. Es un error confirmado por el desarrollador;
- el ajuste del total del movimiento solo corre con `PRJ_PARAGUAY`;
- la diferencia se calcula en JS, una sola vez sobre `MONTO_CUOTA` al cargar la grilla, y no sobre
  el monto que realmente se paga;
- la cuenta se elige por fila y se toma la de la última fila recorrida;
- si no hay cuenta configurada, la diferencia se pierde sin aviso;
- los comprobantes con moneda y cotización inconsistentes (11 en la base de FUTURO) generarían
  diferencias absurdas.

## What Changes

- La diferencia de cotización SHALL aplicarse **a todos los clientes**, sin depender de
  `PRJ_FUTURO` ni de `PRJ_PARAGUAY`. Lo que sigue variando por país son las retenciones.
- **Coeficiente con guarda:** `PROC_PAGOS_PROVEEDORES` calcula el coeficiente como cotización del
  pago / cotización de la factura, pero lo fija en 1 cuando cualquiera de las dos es ≤ 1 (moneda
  local o dato inconsistente).
- **Diferencia por fila en la BD:** `PROC_GET_SEMI_PAGO_X_FILTRO` devuelve `DIFERENCIA_COTIZACION =
  MONTO_PAGADO × (coeficiente − 1)`, redondeada a `DECIM_COMP`. Se recalcula cada vez que cambia el
  monto pagado: al tildar la fila o al editar el monto. El JS deja de calcularla.
- **Diferencia total y cuenta al grabar:** un SP nuevo, `PROC_GET_DIF_COTIZ_PAGO_PROV`, suma la
  diferencia de las filas pagadas. Según el signo de esa suma elige la cuenta `CUENTAS_FONDOS` de la
  empresa con `ES_DIF_COTIZACION_DEBE = 1` (si es positiva) o `ES_DIF_COTIZACION_HABER = 1` (si es
  negativa). Si la diferencia no es 0 y no hay cuenta, **el pago se bloquea con un error**.
- **Movimiento de fondos:**
  - Si la diferencia es positiva: `Total` = total + diferencia, con una línea al debe en la cuenta de
    diferencia.
  - Si es negativa: `Total` = total, con una línea al haber por el valor absoluto.
  - La cuenta del proveedor sigue al debe por el total pagado, como hoy.
  - En FUTURO, que hoy arma el movimiento sin cuentas externas y con `SALDO_DEBE`, se agrega solo la
    línea de diferencia; lo demás queda como está.

## Capabilities

### New Capabilities
- `pagoaproveedores/diferencia-cotizacion-pago`: cálculo, imputación y validación de la diferencia
  de cotización al pagar comprobantes de proveedor en moneda extranjera.

### Modified Capabilities
_(ninguna: no hay specs previos de `pagoaproveedores`)_

## Impact

- **Formulario:** `JK3-ADA/Forms/1111210176-pagoaproveedores/`, en
  `eventos/1111210176-FORM_SCRIPTS.js`:
  - `cargarSemiPagoProveedorXFiltro()`: se va el cálculo JS y el loop de `PROC_GET_CUENTA_FONDO_DIF`.
  - `SeleccionarGridCredito()` y `actualizarMontoPagado()`: refrescan `DIFERENCIA_COTIZACION` de la
    fila.
  - `ContinuaRegistrarPagoProveedor()`: diferencia y cuenta desde la BD, para todos los clientes.
- **Tools MCP:** `crear_webservice_desde_procedure` (`PROC_GET_DIF_COTIZ_PAGO_PROV`, linkeado al
  formulario). No cambia la estructura de controles. `compilar_y_previsualizar` al final.
- **BD** (scripts en `db-scripts/pagoaproveedores/pendientes/`):
  - Se modifica `PROC_PAGOS_PROVEEDORES` (guarda del coeficiente). Necesita rollback.
  - Se modifica `PROC_GET_SEMI_PAGO_X_FILTRO` (diferencia calculada). Necesita rollback.
  - Nuevo `PROC_GET_DIF_COTIZ_PAGO_PROV`.
  - Sin cambios de esquema.
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `PROC_PAGOS_PROVEEDORES`: `abm/pagoaproveedores` (webservice `PROC_PAGOS_PROVEEDORES`) y
    `abm/no_usar_pago_proveedores` (webservice `Get_Pago_Proveedores`). Riesgo **MEDIO** para los
    dos: misma firma, cambia la lógica interna. Solo cambia el coeficiente de comprobantes con
    cotización ≤ 1, que hoy ya es incorrecto. El segundo formulario está marcado "no usar".
  - `PROC_GET_SEMI_PAGO_X_FILTRO`: solo `abm/pagoaproveedores`. Riesgo **MEDIO**: misma firma;
    `DIFERENCIA_COTIZACION` deja de venir en 0.
  - `PROC_GET_CUENTA_FONDO_DIF`: solo `abm/pagoaproveedores`. Deja de usarse desde el JS y no se
    modifica.
- **Dependencias nuevas** en `dependencias/dependencias.json`: webservice
  `PROC_GET_DIF_COTIZ_PAGO_PROV`, que lo agrega la tool al linkear.
- **Fuera de alcance:**
  - `abm/pago_masivo_proveedores`: lo aborda el desarrollador después.
  - Conversión al cargar la factura: va en el change hermano
    `ap-ticket-74481-factura-proveedor-moneda-extranjera`.
  - Cambios en el cálculo de retenciones por país.
