# Design

## Context

Ver proposal.md (Why). Flujo actual de `recepcion_mercaderia` (1002011643):

```
DET_COMPROBANTES_PROVEEDORES (línea OC: CANTIDAD, TOTAL, CANTIDAD_PENDIENTE)
        │  PROC_DET_CBTES_PEND_PREVS_CIRC  (ws getDetComprobantesPendientesCircuitoCompra)
        │    PRECIO_COMPRA_FINAL = TOTAL / CANTIDAD_PENDIENTE      ← error
        ▼
SEMI_DET_CIRCUITO_COMPRAS ── grilla ORDENES_COMPRAS (SUBTOTAL = PCF × CANT_A_APROBAR)
        │  PROC_SET_DET_CIRCUITOS_COMP_JK3  (reenvía PCF tal cual)
        ▼
PROC_GEN_RECEPCION_MERCADERIA:  MONTO_AUX = PCF × CANTIDAD_A_APROBAR
        → JKMT_TOTAL_IMP_ART_PROV_INV → NETO / IVA de DET_COMPROBANTES_PROVEEDORES
```

`PROC_DET_CIRCUITOS_COMPRAS` (otro armador del mismo staging) ya usa `TOTAL / CANTIDAD`.

La factura sale de la recepción por el mismo staging:

```
DET_COMPROBANTES_PROVEEDORES (línea de RECEPCIÓN)
        │  circuitosposibles · BTNPROCESARTAREASPENDIENTES_CLICK
        │  PROC_DET_CBTES_PEND_PREVS_CIRC  (ws detCbtesPendPrevsCirc)   ← mismo error
        ▼
SEMI_DET_CIRCUITO_COMPRAS
        │  PROC_GEN_PRE_FACTURACION_PROV  (ws genPreFacturacionOrdenCompra)
        │    MONTO_AUX = PCF × CANTIDAD_PENDIENTE
        ▼
SEMI_COMPROBANTES_PROVEEDORES / SEMI_DET_COMPROBANTES_PROV → abm/facturaproveedor (graba)
```

Consecuencias: la factura hereda el precio unitario de la recepción (si la recepción está inflada, la
factura también, salvo corrección manual), y una recepción facturada en partes repite el error en la
segunda factura.

Al grabar, `BTNGENERARORDENCOMPRA_CLICK` abre `ReporteNotaPedido` y vuelve a `circuitosposibles` con
`ReporteJKMT.stimulsoft(...).then(volverACircuitosPosibles, volverACircuitosPosibles)`. Ese patrón
supone la versión `async` de `api/cReporteJKMT.js` (HONDURAS); en DESARROLLO `stimulsoft` es síncrona,
devuelve `undefined` y el `.then` lanza `TypeError`, así que el operador queda en el formulario.

## Goals / Non-Goals

**Goals:**
- Que `PRECIO_COMPRA_FINAL` sea el precio unitario con impuestos de la línea de origen, sea cual sea
  la cantidad pendiente.

- Corregir en futuro-prod las recepciones ya grabadas con líneas infladas, con rollback exacto.
- Que el operador vuelva a `circuitosposibles` tras grabar la recepción, sea cual sea la versión de
  `api/cReporteJKMT.js` de la instancia.

**Non-Goals:**
- Tocar `PROC_GEN_RECEPCION_MERCADERIA`, `PROC_SET_DET_CIRCUITOS_COMP_JK3` o el cálculo de importes
  del JS del formulario.
- Tocar `api/cReporteJKMT.js` o el mismo patrón en `ordenescompra` (change aparte).
- Corregir el costo de stock (`HIST_MOVIMIENTOS_ARTICULOS`), facturas u otras bases de clientes.

## Decisions

- **Corregir en el origen del staging, no en la generación.** Alternativas: (a) que
  `PROC_GEN_RECEPCION_MERCADERIA` recalcule el precio leyendo la línea de OC; (b) recalcular
  `PRECIO_COMPRA_FINAL` en el JS. Se descartan: el valor erróneo nace en
  `PROC_DET_CBTES_PEND_PREVS_CIRC` y lo consumen también la grilla (SUBTOTAL visible) y otros tres
  formularios. Corregirlo ahí arregla todo con una sola expresión y deja el precio coherente entre
  los dos armadores del staging. Por el mismo motivo, tampoco se toca
  `PROC_GEN_PRE_FACTURACION_PROV`: la factura desde la recepción queda bien con la misma expresión.
- **`IIF(DCP.CANTIDAD = 0, 0, DCP.TOTAL / DCP.CANTIDAD)`**: mismo patrón de guarda que la expresión
  actual y que `PROC_DET_CIRCUITOS_COMPRAS`.
- **Script `CREATE OR ALTER` completo** del procedure con la firma actual de DESARROLLO (extraída con
  `extract_ddl`): idempotente, sin cambio de parámetros ni de columnas de salida.

- **Redirección tras el reporte: envolver la llamada en una promesa propia.**
  ```js
  new Promise(function (resolve) {
      resolve(ReporteJKMT.stimulsoft('ReporteNotaPedido', parametros, '', false));
  }).then(volverACircuitosPosibles, volverACircuitosPosibles);
  ```
  Con la librería síncrona, `window.open` ya corrió, la promesa resuelve con `undefined` y navega; si
  lanza una excepción, el executor la convierte en rechazo y también navega. Con la `async`,
  `resolve(promesa)` adopta su estado, así que espera la apertura igual que hoy. Alternativas
  descartadas: `Promise.resolve(stimulsoft(...))` (una excepción síncrona escapa sin navegar) y
  preguntar `typeof resultado.then` (más ramas para el mismo efecto). Se mantiene `.then(fn, fn)` y
  `volverACircuitosPosibles` del `FORM_SCRIPTS`, como en el change anterior.

### Corrección de datos en futuro-prod

- **Selección**: líneas de recepciones por circuito no anuladas, unidas a su línea de OC por
  `DET_COMPROBANTES_PROV_ASOC` (`COD_COMPROBANTE_PROV_DESTINO`/`ORDEN` → `COD_COMPROBANTE_PROV_ORIGEN`/
  `ORDEN_ORIGEN`), con `D.TOTAL - D.CANTIDAD × O.TOTAL / O.CANTIDAD > 1`. Solo se corrige lo inflado:
  las 2 recepciones con total menor al calculado (202452, 234035) no responden a este bug. Se excluyen
  y listan las líneas con `IMPUESTO`/percepciones o con más de una alícuota.
- **Valores nuevos**: proporcionales a la línea de OC (`ROUND(O.NETO × D.CANTIDAD / O.CANTIDAD, 2)`,
  ídem `NO_GRAVADO`/`EXENTO`; `IVA` = total correcto − los anteriores). Alternativa descartada:
  `JKMT_TOTAL_IMP_ART_PROV_INV`, que usa la alícuota vigente a la fecha de ejecución y no la de la
  OC.
- **Qué se escribe**: `TOTAL` de cabecera y detalle son columnas calculadas, así que se actualizan
  `NETO`, `NO_GRAVADO`, `EXENTO`, `IVA` del detalle y el `IMPORTE` de la única alícuota de IVA de la
  línea; después `PROC_SET_PROV_ACT_TOTALES` por comprobante recalcula la cabecera (el mismo
  procedure que usa `PROC_GEN_RECEPCION_MERCADERIA`).
- **Respaldo y rollback**: tablas `BKP_RM_CIRC_DET`, `BKP_RM_CIRC_ALI` y `BKP_RM_CIRC_CAB` con
  *todas* las líneas, alícuotas y cabeceras de los comprobantes afectados (no solo lo corregido),
  porque `PROC_SET_PROV_ACT_TOTALES` reescribe impuestos de todas las líneas del comprobante desde
  sus alícuotas. La corrección lee los valores nuevos de esas mismas tablas, así el respaldo es
  también el registro de qué se cambió. Alternativa descartada (elegida por el desarrollador): script
  de rollback generado por `SELECT`, que evita DDL en producción pero depende de guardar un archivo
  antes de corregir.
- **Ejecución**: la corre el desarrollador a mano (el agente no ejecuta en bases de clientes y
  `firebird-clientes` es de solo lectura). Scripts en
  `db-scripts/recepcion_mercaderia/correccion-futuro-prod/`, fuera del flujo `pendientes/`. Cada
  script deja el `COMMIT` a mano después de sus consultas de verificación.
- **Acceso directo a tablas**: es una corrección puntual de datos, no lógica de negocio; la
  excepción a "acceso vía SP" queda documentada en este design.

## Risks / Trade-offs

- [Redondeo: TOTAL/CANTIDAD × pendiente puede diferir en centésimos de la suma exacta de lo
  pendiente] → `PRECIO_COMPRA_FINAL` es `NUMERIC(18,3)` y `PROC_GEN_RECEPCION_MERCADERIA` ya ajusta
  el residuo contra el IVA; la diferencia es despreciable frente al error actual.
- [Otros consumidores (`generar_orden_compra`, `pedir_cotizacion`, `circuitosposibles`) cambian de
  valor cuando hay recepciones parciales] → hoy reciben un valor incorrecto en ese mismo caso; sin
  recepciones previas el valor es idéntico. Se verifica con un smoke de cada uno.
- [La corrección corre sobre producción con usuarios activos] → ejecutarla fuera de horario, primero
  en una copia de futuro-prod, revisar la verificación antes del `COMMIT`; rollback por
  `02-rollback.sql` mientras existan las `BKP_`.
- [El costo de stock queda inflado en `HIST_MOVIMIENTOS_ARTICULOS`] → decisión del desarrollador;
  la corrección de stock queda para otro change si hace falta.
- [Recepciones infladas aún sin facturar pasan su precio inflado a la factura aunque el procedure ya
  esté corregido] → correr la corrección de datos antes de facturarlas, o inmediatamente después del
  pase del procedure a futuro-prod.
- [Una recepción se modifica (o se factura) entre la corrección y un rollback] → el rollback pisa los
  valores con los respaldados; confirmar o limpiar las `BKP_` apenas se valide la corrección.
- [El bloqueador de popups puede suprimir el `window.open` de la versión `async`] → riesgo R1 del
  change anterior, sin cambios: este ajuste no lo empeora ni lo corrige.
- [El DDL de DESARROLLO podría diferir del de clientes] → hoy coincide con futuro-prod en la
  expresión; el pase a clientes se hace por el circuito habitual de versiones, fuera de este change.

## Migration Plan

1. Respaldar el DDL actual a `db-scripts/recepcion_mercaderia/rollback/`.
2. Aplicar el script de `pendientes/` en DESARROLLO (vía `jkmate-apply`, con confirmación).
3. Rollback: ejecutar el script de `rollback/`.
4. Filas de `SEMI_DET_CIRCUITO_COMPRAS` cargadas antes del cambio conservan el precio viejo: se
  descartan recargando la grilla, no se generan.
5. Corrección de futuro-prod, después de que el procedure corregido esté en esa base (si no, se
  siguen generando recepciones infladas) y lo antes posible tras el pase, para que las recepciones
  pendientes de facturar no pasen su precio inflado a la factura: `01-respaldo-y-correccion.sql` → verificación → `COMMIT`;
  si algo sale mal, `ROLLBACK` antes del commit o `02-rollback.sql` después; cuando queda confirmada,
  `03-limpieza.sql`.
