**Ticket JKmate:** #74481 -- FACTURA PROVEEDOR WEB EN DOLARES

# Proposal

## Why

FUTURO S.A. (ticket #74481) carga facturas de proveedor en dólares desde el formulario web
`abm/ordenescompra`. Hoy la pantalla deja elegir la moneda (`moneda`) y la cotización (`cotizacion`)
y los graba en el comprobante, pero no convierte ningún importe: una factura de USD 100 a 7.000 queda
grabada en 100 y no en 700.000 Gs. La convención del sistema, igual que en Delphi y en los 1.211
comprobantes en USD que ya tiene la base de FUTURO, es que los importes del comprobante se guardan en
moneda local, a la cotización de la factura, y que `COD_MONEDA`/`COTIZACION` queden como referencia.
Además, ese importe en moneda local es lo que después usa Pago a Proveedores para calcular la
diferencia de cotización (change hermano `ap-ticket-74481-pago-proveedores-dif-cotizacion`).

## What Changes

- **Solo en la modalidad factura** (`param_modalidad = 'FACTURACIONPROVEEDORES'`, tipo de comprobante
  `Factura`), y solo si la moneda del comprobante no es la local y la cotización es mayor que 1:
  - La carga sigue en la moneda del comprobante: la grilla de artículos, el neto, el IVA y el total
    se ven y se editan en esa moneda.
  - Al lado del total aparece un control nuevo, de solo lectura, con el **total en moneda local**. Lo
    calcula la base línea por línea, con el mismo criterio que se usa al grabar.
  - **Al confirmar la factura**, `PROC_GUARDAR_SEMI_COMPPROVEEDOR` convierte a moneda local, antes de
    pasar de las tablas SEMI a las reales, el detalle (precio, neto, no gravado, exento, descuentos y
    recargos), las alícuotas (base y monto) y el ajuste de redondeo. **Cada importe se redondea por
    línea** a los decimales de compras (`DECIM_COMP`), y los totales de la cabecera salen de sumar
    esas líneas. Ese redondeo es el que vale.
  - Las cuotas (cuenta corriente) y el movimiento de fondos (contado) se arman con el total en moneda
    local que devuelve la base, no con `$("#total")`.
- Nota de crédito, nota de débito, orden de compra y nota de pedido no cambian. Tampoco cambian las
  facturas en moneda local: la conversión no se aplica y el total en moneda local coincide con el
  total.
- Una factura ya grabada en moneda extranjera queda guardada, y se muestra, en moneda local.

## Capabilities

### New Capabilities
- `ordenescompra/factura-proveedor-moneda-extranjera`: carga de una factura de proveedor en moneda
  extranjera, con total en moneda local visible y conversión línea por línea al confirmar.

### Modified Capabilities
_(ninguna: los specs existentes de `ordenescompra` —impresión, imputación de NC, número Honduras— no
cambian sus requerimientos)_

## Impact

- **Formulario:** `JK3-ADA/Forms/1002011537-ordenescompra/`
  - `eventos/1002011537-FORM_SCRIPTS.js`: `calcularTotales()` muestra el total en moneda local;
    `grabarFacturaProveedor()` y `continuarRetencionesGuardadas()` usan ese total para
    `param_Total`/cuotas y para el movimiento de fondos de contado (ramas factura).
  - El evento `BTNGRABAR_CLICK` (control 100201018) existe en la BD pero no se proyecta en
    `eventos/`. No se toca: solo despacha a `grabarFacturaProveedor()`.
- **Tools MCP (estructura):** `crear_control` (INPUT TEXT de solo lectura `totalMonedaLocal`,
  `jk_Moneda`, `col-md-2`, junto a `total`), `crear_webservice_desde_procedure`
  (`PROC_GET_SEMI_COMP_PROV_TOT_MON`, linkeado al formulario) y `compilar_y_previsualizar`.
- **BD** (scripts en `db-scripts/ordenescompra/pendientes/`):
  - Nuevo `PRV_GET_COTIZ_SEMI_COMP_PROV`: decide si corresponde convertir y con qué cotización y
    decimales.
  - Nuevo `PRV_CONV_SEMI_COMP_PROV_MON`: convierte las tablas SEMI línea por línea.
  - Nuevo `PROC_GET_SEMI_COMP_PROV_TOT_MON`: devuelve el total en moneda y en moneda local, sin
    escribir nada.
  - Se modifica `PROC_GUARDAR_SEMI_COMPPROVEEDOR`: invoca `PRV_CONV_SEMI_COMP_PROV_MON` antes de
    copiar. Necesita rollback.
  - Sin cambios de esquema (no hay tablas ni columnas nuevas).
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `PROC_GUARDAR_SEMI_COMPPROVEEDOR` lo usa solo `abm/ordenescompra` (webservice
    `guardarSemiComprteProv`). Riesgo **MEDIO**: cambia la lógica interna con la misma firma, y
    también lo atraviesan la NC y la ND de este formulario, que la conversión excluye por tipo de
    comprobante.
  - `PROC_SET_SEMI_PROV_ACT_TOTALES` se invoca sin modificarse.
- **Dependencias nuevas** a declarar en `dependencias/dependencias.json` (lo hace la tool al
  linkear): webservice `PROC_GET_SEMI_COMP_PROV_TOT_MON`.
- **Fuera de alcance:**
  - Retenciones de facturas en moneda extranjera para COL/ECU (`PROC_GEN_SEMI_RETENCIONES_JK3`). Su
    base seguiría en la moneda del comprobante: es una limitación conocida, que queda como follow-up.
  - Pago a Proveedores: va en el change hermano.
  - Pago masivo.
