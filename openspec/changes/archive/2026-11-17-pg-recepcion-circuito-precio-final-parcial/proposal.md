# Proposal

## Why

Al recepcionar mercadería por circuito (`abm/recepcion_mercaderia`, 1002011643) una línea de OC que
ya tuvo una recepción parcial, el comprobante se graba con el total **completo** de la línea de la
OC y no con cantidad recibida × precio. Caso real en futuro-prod: comprobante 246344 (OC origen
244465) grabado por 55.487.500 cuando correspondía 10.062.500. Infla cuenta corriente del proveedor,
asiento contable y costo de stock.

La causa es `PROC_DET_CBTES_PEND_PREVS_CIRC`, que arma la tabla de staging
`SEMI_DET_CIRCUITO_COMPRAS` con `PRECIO_COMPRA_FINAL = DCP.TOTAL / DCP.CANTIDAD_PENDIENTE`:
`DCP.TOTAL` corresponde a la cantidad original de la línea, no a la pendiente. Después
`PROC_GEN_RECEPCION_MERCADERIA` calcula `PRECIO_COMPRA_FINAL * CANTIDAD_A_APROBAR`, que con la
cantidad pendiente reproduce el total completo de la línea.

La factura del proveedor se arma desde la recepción con el mismo procedure: `abm/circuitosposibles`
(botón *Procesar tareas pendientes*) carga las líneas de la recepción con
`PROC_DET_CBTES_PEND_PREVS_CIRC` y `PROC_GEN_PRE_FACTURACION_PROV` arma la prefactura con
`PRECIO_COMPRA_FINAL * CANTIDAD_PENDIENTE`, que se confirma en `abm/facturaproveedor`. Por eso la
factura hereda el precio de la recepción (inflado si la recepción lo está) y repite el mismo error si
una recepción se factura en partes. Es la queja del cliente: con entregas parciales (féretros, pedido
mensual) los montos de la OC, la recepción y la factura no coinciden.

Además, al grabar la recepción en DESARROLLO, `BTNGENERARORDENCOMPRA_CLICK` falla con `Uncaught
TypeError: can't access property "then", ReporteJKMT.stimulsoft(...) is undefined`: el reporte se
abre pero el operador no vuelve a `circuitosposibles` (la recepción ya quedó grabada). El `.then` lo
agregó `ap-circuito-compras-esperar-impresion-antes-de-redirigir` (2026-09-17) sobre la versión
`async` de `api/cReporteJKMT.js` de HONDURAS; en DESARROLLO la librería es síncrona y no devuelve
promesa.

## What Changes

- `PROC_DET_CBTES_PEND_PREVS_CIRC`: el precio final unitario pasa a calcularse sobre la cantidad
  original de la línea (`DCP.TOTAL / DCP.CANTIDAD`), igual que ya hace `PROC_DET_CIRCUITOS_COMPRAS`.
  Misma firma, mismas columnas de entrada y salida; solo cambia la expresión.
- Sin cambios en `PROC_GEN_RECEPCION_MERCADERIA` ni en `PROC_GEN_PRE_FACTURACION_PROV`, ni en el
  cálculo de importes del JS: con un precio unitario correcto producen el importe correcto (el
  SUBTOTAL inicial de la grilla, el comprobante de recepción y la prefactura).
- `BTNGENERARORDENCOMPRA_CLICK` de `recepcion_mercaderia`: la navegación a `circuitosposibles` se
  encadena a `ReporteJKMT.stimulsoft(...)` de forma compatible con la versión síncrona (DESARROLLO) y
  la `async` (HONDURAS) de la librería. Solo edición del evento existente, sin cambios de estructura.
- `CONTROL_GRID_100202446_14_BLUR` (cambio de "Cant. recibida" en `ORDENES_COMPRAS`): recalcula el
  Total de la cabecera (`calcularTotales()`) después de actualizar el `SUBTOTAL` de la fila; hoy queda
  el total anterior (visual: lo grabado ya es correcto).
- Corrección de datos en futuro-prod: script que corre el desarrollador a mano y corrige las ~150
  recepciones por circuito ya generadas con líneas infladas (desde 2022, incluida 246344). Corrige
  detalle (`NETO`, `NO_GRAVADO`, `EXENTO`, `IVA`), alícuotas y cabecera, con respaldo previo en
  tablas `BKP_` y script de rollback que restaura el estado exacto. Ninguna de esas recepciones tiene
  asiento ni cuotas; 136 ya tienen factura, que es otro comprobante y no se toca.

Fuera de alcance:
- Costo de stock de esas recepciones (`HIST_MOVIMIENTOS_ARTICULOS.PRECIO_COSTO`, que hoy guarda el
  `NETO` inflado de la línea): queda como está.
- Las facturas ya grabadas a partir de las recepciones afectadas. Las recepciones infladas todavía
  sin facturar sí quedan cubiertas por la corrección de datos, que conviene correr antes de que se
  facturen.
- Diferencias entre el precio acordado en la OC y el que factura el proveedor: se resuelven editando
  "Precio Compra" en la grilla de recepción, que ya existe (igual en DESARROLLO y futuro-prod).
- Corrección en otras bases de clientes: el script es solo para futuro-prod.
- Que el evento de cambio de cantidad (columna 14 de `ORDENES_COMPRAS`) no recalcule
  `PRECIO_COMPRA_FINAL`: no causa diferencias mientras el precio unitario de carga sea correcto.
- `api/cReporteJKMT.js` (librería de plataforma, read-only): no se toca.
- `ordenescompra` (1002011537) tiene el mismo `.then` sobre `stimulsoft` en `FORM_SCRIPTS`
  (`continuarGuardarOrdenCompra` e `imprimirComprobante`) y falla igual en DESARROLLO: queda para un
  change aparte. `generar_orden_compra` no lo usa.

## Capabilities

### New Capabilities
- `recepcion_mercaderia/precio-recepcion-parcial`: importe de las líneas del comprobante de
  recepción de mercadería por circuito cuando la línea de la OC tiene recepciones previas.

### Modified Capabilities
- `recepcion_mercaderia/impresion-orden-compra-recepcionada`: la vuelta a `circuitosposibles` no
  depende de que `ReporteJKMT.stimulsoft` devuelva una promesa.

## Impact

- **Código / formulario**: `JK3-ADA/Forms/1002011643-recepcion_mercaderia/` — se edita el evento
  existente `eventos/1002011643-100202447-BTNGENERARORDENCOMPRA_CLICK.js` (solo la llamada a
  `stimulsoft`) y `eventos/1002011643-100202446-14-CONTROL_GRID_100202446_14_BLUR.js` (se agrega
  `calcularTotales()` al final). El precio llega por la carga vía `getDetComprobantesPendientesCircuitoCompra` en
  `eventos/1002011643-FORM_SCRIPTS.js` y la grabación vía `PROC_SET_DET_CIRCUITOS_COMP_JK3`, sin cambios.
- **Tools MCP**: ninguna estructural (sin controles, columnas ni eventos nuevos); `compilar_y_previsualizar`
  tras editar el evento.
- **BD**: `CREATE OR ALTER PROCEDURE PROC_DET_CBTES_PEND_PREVS_CIRC`, misma firma
  (`db-scripts/recepcion_mercaderia/pendientes/PROC_DET_CBTES_PEND_PREVS_CIRC.sql`), con rollback
  previo. Sin cambios de esquema en DESARROLLO.
- **BD de producción (futuro-prod)**, fuera del flujo `pendientes/`→DESARROLLO, lo corre el
  desarrollador a mano: scripts en `db-scripts/recepcion_mercaderia/correccion-futuro-prod/`.
  Crea las tablas de respaldo `BKP_RM_CIRC_DET`, `BKP_RM_CIRC_ALI` y `BKP_RM_CIRC_CAB` (DDL en
  producción), actualiza `DET_COMPROBANTES_PROVEEDORES`, `DET_COMPROBANTES_PROV_ALICUOTAS` y
  `COMPROBANTES_PROVEEDORES`, y ejecuta `PROC_SET_PROV_ACT_TOTALES`. Las tablas `BKP_` se borran
  con un script aparte cuando la corrección queda confirmada.
- **Dependencias nuevas**: ninguna.
- **Consumidores de `PROC_DET_CBTES_PEND_PREVS_CIRC`** (`JKMT_DONDE_SE_USA`). Todos con riesgo
  **MEDIO** (cambia solo la lógica interna, misma firma):
  - `abm/recepcion_mercaderia` (riesgo MEDIO): `FORM_SCRIPTS` vía
    `getDetComprobantesPendientesCircuitoCompra`. Es el formulario que se corrige.
  - `abm/generar_orden_compra` (riesgo MEDIO): `FORM_SCRIPTS` vía
    `getDetComprobantesPendientesCircuitoCompra`. Recibe el precio final unitario correcto si la
    línea de origen tiene recepciones parciales.
  - `abm/pedir_cotizacion` (riesgo MEDIO): `FORM_ONLOAD` vía `getDetComprobantesPendientesCircuitoCompra`.
  - `abm/circuitosposibles` (riesgo MEDIO): `GRILLATAREASAUTORIZAR_SELECCIONFILA` y
    `BTNPROCESARTAREASPENDIENTES_CLICK` vía `detCbtesPendPrevsCirc`. Es el camino de la factura desde
    la recepción (→ `genPreFacturacionOrdenCompra` / `PROC_GEN_PRE_FACTURACION_PROV` →
    `abm/facturaproveedor`): pasa a facturar cantidad × precio unitario de la línea de recepción.
  - Sin recepciones previas sobre la línea (`CANTIDAD_PENDIENTE = CANTIDAD`) el valor es idéntico
    al actual para todos los consumidores.
