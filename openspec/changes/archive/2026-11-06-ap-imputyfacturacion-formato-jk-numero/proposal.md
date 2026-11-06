# Proposal

## Why

En `1111111704-imputyfacturacion` (detectado en PRJ_TEPIC, afecta a todos los clientes) la grilla `GRILLACUOTAS`
mezcla dos esquemas de formato numérico: el viejo por código (`formatearNumeroinicio`, `formatearNumero`,
`SeparadordeMiles`, `validaNumericos`, fijo a coma decimal y punto de miles) y las clases `jk_Numero`/`jk_Moneda`,
que formatean según `PROC_GET_FORMATO__MONEDA`. La columna Moratorio (`PUNITORIO`, `CONTROL_GRID_11096_12`) ya
tiene `jk_Numero`, pero se pinta con el esquema viejo y su `ONOBTENERVALOR` devuelve texto. Eso produce dos fallas:

- Al deseleccionar y volver a seleccionar una cuota, `CheckSel_CheckedChanged` suma
  `CAPITAL + INTERES + CALC_GASTOS + PUNITORIO - DESCUENTO` con `PUNITORIO` en texto. La suma concatena en vez de
  sumar, y el importe a cancelar cambia en cada vuelta hasta llegar a `NaN`.
- Al editar el moratorio, `validarDatos` aplica `formatearNumero` al valor real de `jk_Numero` (`"150.75"`).
  Borra el punto y el importe se multiplica por 100.

## What Changes

- Las columnas de importes de `GRILLACUOTAS` (`TOTAL`, `CANCELA`, `DESCUENTO`, `PUNITORIO`, `CALC_GASTOS` y
  `MONTO_MONEDA_ORIGINAL`) usan solo la clase `jk_Numero`, que reemplaza a `ordenarnum`.
- Los totales del pie (`lblTotal`, `lblcancelar`, `lblPunitorios`, `lblValorGastoGral`, `lblValorDescuentoGral`)
  y `txtPagoCuenta` usan `jk_Moneda`, que reemplaza a `ordenarnum`. Pasan a mostrar el símbolo de la moneda.
- Se elimina el esquema viejo de formateo y parseo en los eventos del formulario. Los eventos escriben y leen
  números sin formato, y las clases dan el formato.
- Las sumas que arman el importe a cancelar operan siempre sobre números. Deseleccionar y volver a seleccionar
  una cuota da siempre el mismo importe.
- `PROC_CONSULTA_DEUDA_AGRUP_SEMI` redondea los importes que devuelve a la cantidad de decimales de la moneda
  corriente (`PROC_GET_FORMATO__MONEDA`). Así las clases no truncan decimales sobrantes.
- **Excepción provisoria:** los pies de totales de `GRDDEVENGAMIENTO` se arman como HTML en `ONPINTARCELDA`,
  donde la clase no aplica. Ahí se usa `formatearNumeroVisualSinMoneda`, que respeta la configuración, y queda
  anotado como deuda para pasar a un esquema por clase.

## Capabilities

### New Capabilities
- `imputyfacturacion/formato-importes-cuotas`: cómo se muestran, se editan y se suman los importes de las cuotas
  a cobrar y de sus totales, según la configuración numérica de la instalación.

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111704-imputyfacturacion/`
  - `form.json`: columnas `CONTROL_GRID_11096_4`, `_16`, `_11`, `_12`, `_13` y `_26` de `GRILLACUOTAS`, y los
    controles `lblTotal`, `lblcancelar`, `lblPunitorios`, `lblValorGastoGral`, `lblValorDescuentoGral` y
    `txtPagoCuenta` (cambio de `CLASE`).
  - `eventos/`: `GRILLACUOTAS_ONPINTARCELDA`, `CONTROL_GRID_11096_11_*` y `_16_*` (`KEYUP`, `KEYPRESS`,
    `ONOBTENERVALOR`), `CONTROL_GRID_11096_12_ONOBTENERVALOR`, `BTNPAGOCUENTA_CLICK`, los dos
    `GRDDEVENGAMIENTO_ONPINTARCELDA` y `FORM_SCRIPTS` (`SumaTatal`, `SeleccionarPago`,
    `CheckSel_CheckedChanged` y `validarDatos`).
  - `pTotal` no es un control: es HTML embebido y oculto. Solo recibe el número sin formato.
- **Tools MCP**: `modificar_columna_grilla` y `modificar_control` para la `CLASE`, y edición directa de los
  `.js` de eventos existentes. Después, `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. Se modifica la lógica interna de `PROC_CONSULTA_DEUDA_AGRUP_SEMI`, con la misma
  firma: `db-scripts/imputyfacturacion/pendientes/proc-consulta-deuda-agrup-semi-redondeo.sql`, con rollback
  previo.
  - Consumidores (`JKMT_DONDE_SE_USA`): webservice `consultaDeudaAgrupSemi`, usado solo por
    `abm/imputyfacturacion` (`FORM_SCRIPTS`). Riesgo **MEDIO**: cambia la lógica interna y la firma es la misma.
- **Fuera de alcance**:
  - `apiJKMT.js`: la librería de plataforma, con `normalizarNumero`, que trunca.
  - El SP de PRJ_ODONTOS `PROC_CONSULTA_DEUDA_AGRUPSEMJK3`, que no existe en DESARROLLO.
  - El mensaje de saldo a favor de `FORM_SCRIPTS.js:1346`, que ya usa `formatearNumeroVisual`.
- **Dependencias nuevas**: ninguna.
