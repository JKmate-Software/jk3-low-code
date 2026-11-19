# Design

## Context

El motivo está en proposal.md, sección Why. Así funciona hoy la factura de proveedor en
`ordenescompra`:

- Mientras se carga, el comprobante vive en tablas SEMI (`SEMI_COMPROBANTES_PROVEEDORES`,
  `SEMI_DET_COMPROBANTES_PROV`, `SEMI_DET_COMP_PROV_ALICUOTAS`). Los totales de la cabecera los
  recalcula `PROC_SET_SEMI_PROV_ACT_TOTALES`, sumando el detalle (neto, no gravado, exento) y las
  alícuotas (`MONTO_IVA`). `TOTAL` es un campo calculado, tanto en la cabecera como en el detalle.
- `BTNGRABAR_CLICK` (control 100201018) llama a `grabarFacturaProveedor()` para factura, NC y ND.
  Esa función graba la cabecera SEMI (`setSemiProvUpdJK3`, con `COD_MONEDA`/`COTIZACION`) y después,
  según condición de compra y precompilador, sigue por una de estas ramas:
  - modal de cuotas (`cargarDatosGeneralesModalCuotas` → `cargarPlanCuotas`, que usa `param_Total`);
  - movimiento de fondos de contado, que usa `$("#total")`;
  - retenciones (`generarRetenciones`, solo PRJ_COLOMBIA/PRJ_ECUADOR), que después sigue a
    `continuarRetencionesGuardadas`.
- Todas las ramas terminan en `seguirEjecutando()`, que llama a `guardarSemiComprteProv` →
  `PROC_GUARDAR_SEMI_COMPPROVEEDOR`: copia SEMI → reales, cuotas, movimiento y retenciones, en una
  sola transacción.
- Si el operador cancela el modal de cuotas o el de movimiento de fondos, vuelve a la pantalla con
  las SEMI intactas y puede editar y volver a grabar.

## Goals / Non-Goals

**Goals:**
- La conversión vive en la BD (BD-01) y se hace una sola vez por comprobante, sin depender de
  cuántas veces se toque Grabar.
- El total en moneda local que se muestra en pantalla, el que se usa para cuotas/contado y el que
  queda grabado son el mismo número.

**Non-Goals:**
- Convertir las retenciones SEMI de COL/ECU (fuera de alcance, ver proposal).
- Cambiar NC/ND u órdenes de compra.
- Agregar columnas a las tablas SEMI.

## Decisions

### D1. Convertir dentro de `PROC_GUARDAR_SEMI_COMPPROVEEDOR`, no al tocar Grabar
La conversión corre al principio del commit, después de la validación de NC del ticket 73367 y antes
de grabar el movimiento y de los INSERT. Se hace con un `EXECUTE PROCEDURE
PRV_CONV_SEMI_COMP_PROV_MON(:PCOD_COMPROBANTE_PROV)`, que actualiza las SEMI en el lugar y dentro de
la misma transacción. Hasta ese momento las SEMI siguen en la moneda del comprobante.

- *Alternativa descartada:* convertir al tocar Grabar. Para que cancelar y volver a grabar no
  duplique la conversión hacía falta una marca de "ya convertido" (DDL sobre
  `SEMI_COMPROBANTES_PROVEEDORES`), y la pantalla tenía que pasar a mostrar moneda local en medio de
  la edición. El desarrollador eligió D1.

### D2. Un SP de cálculo de solo lectura para lo que se arma antes del commit
Las cuotas y el movimiento de contado se arman antes del commit, así que necesitan el total en moneda
local antes de la conversión. `PROC_GET_SEMI_COMP_PROV_TOT_MON(P_COD_COMPROBANTE_PROVEEDOR)` (público,
contrato `RESULTADO`/`MENSAJE_ERROR`) devuelve `TOTAL_MONEDA`, `TOTAL_LOCAL`, `COTIZACION` y
`CONVIERTE`.

`TOTAL_LOCAL` se calcula como la suma de cada importe de detalle y de alícuota, redondeado por
separado, más el ajuste y los descuentos/recargos de la cabecera convertidos. Es la misma fórmula que
el campo calculado `TOTAL`, aplicada a los valores que va a dejar `PRV_CONV_SEMI_COMP_PROV_MON`. Si
`CONVIERTE = 0`, `TOTAL_LOCAL = TOTAL_MONEDA`.

- *Alternativa descartada:* calcular `total × cotización` en JS. Viola BD-01 y no coincide con el
  redondeo por línea.

### D3. Una sola regla de "corresponde convertir": `PRV_GET_COTIZ_SEMI_COMP_PROV`
Este PRV selectable devuelve `COTIZACION` (1 si no corresponde convertir) y `CANT_DECIMALES`
(`PROC_GET_CANT_DECIMALES_COMPRAS`, macro `DECIM_COMP`). Corresponde convertir cuando el tipo de
comprobante es `Factura`, `COALESCE(COTIZACION,1) > 1` y `DATOS_MONEDA(COD_MONEDA, FECHA).COTIZACION
<> 1`. Lo usan D1 y D2, así que la condición y el redondeo no pueden desincronizarse.

- La condición de moneda local se resuelve por `DATOS_MONEDA` = 1 y no por un código fijo. Cubre los
  comprobantes inconsistentes que hay en FUTURO (Gs con cotización 7.200).

### D4. Redondeo por línea a `DECIM_COMP`
`ROUND(x * COTIZACION, CANT_DECIMALES)` por campo y por línea, tanto en detalle como en alícuota. Los
totales de cabecera salen de `PROC_SET_SEMI_PROV_ACT_TOTALES`, que ya suma las líneas.
`SEMI_DET_COMP_PROV_ALICUOTAS.IMPORTE` (el porcentaje) no se toca. `SEMI_DET_COMPROBANTES_PROV.COTIZACION`
guarda la cotización aplicada, para trazabilidad: hoy esa columna se copia a
`DET_COMPROBANTES_PROVEEDORES.COTIZACION` y nadie la carga.

### D5. JS: solo leer el total en moneda local y usarlo
- `calcularTotales()` llama al webservice `PROC_GET_SEMI_COMP_PROV_TOT_MON` después de actualizar
  `total`. Muestra `totalMonedaLocal` cuando `CONVIERTE = 1` y lo oculta si no.
- `grabarFacturaProveedor()` lo vuelve a pedir después de `setSemiProvUpdJK3` (cabecera con
  cotización ya grabada). En la modalidad factura usa `TOTAL_LOCAL` para `param_Total` y para el
  movimiento de contado.
- `continuarRetencionesGuardadas()` usa el mismo valor, guardado en una variable de módulo.
- NC/ND siguen usando `$("#total")`. Igual, el SP devolvería `TOTAL_LOCAL = TOTAL` para ellas.

## Risks / Trade-offs

- **FUTURO no tiene `DECIM_COMP` configurado,** así que `PROC_GET_CANT_DECIMALES_COMPRAS` devuelve 2
  y los Gs se graban con 2 decimales. Las facturas históricas de Delphi están en enteros.
  → Mitigación: es configuración. Si quieren enteros, se carga `DECIM_COMP = 0` en la base del
  cliente, sin tocar código. Se avisa en la tarea.
- **COL/ECU:** las retenciones SEMI de una factura en moneda extranjera quedan sobre importes sin
  convertir. → Mitigación: está fuera de alcance y documentado. FUTURO no es agente de retención
  (rama `PRJ_FUTURO || PRJ_ODONTOS`).
- **Modificar el SP de commit compartido por factura/NC/ND.** → Mitigación: el cambio es una sola
  línea, `PRV_GET_COTIZ_SEMI_COMP_PROV` excluye todo lo que no sea `Factura`, y el rollback queda
  extraído antes de aplicar.
- **Si cambia la cotización de la cabecera entre el cálculo y el commit,** `TOTAL_LOCAL` y lo grabado
  dejan de coincidir. → Mitigación: `grabarFacturaProveedor()` vuelve a pedir `TOTAL_LOCAL` después de
  grabar la cabecera, y la cotización no se edita en los modales.

## Migration Plan

1. Extraer el rollback de `PROC_GUARDAR_SEMI_COMPPROVEEDOR`.
2. Aplicar los scripts, en orden: PRV de cotización → PRV de conversión → SP de total → SP de commit.
3. Crear el webservice y el control, ajustar el JS y compilar.

Rollback: se reaplica `rollback/…-rollback.sql` de `PROC_GUARDAR_SEMI_COMPPROVEEDOR`. Los SP nuevos
quedan sin uso y no hace falta borrarlos.

## Open Questions

- ¿Cuántos decimales van en moneda local para FUTURO? Es `DECIM_COMP`, una configuración que se
  resuelve con el cliente al probar. No cambia el diseño.
