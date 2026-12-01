**Tarea JKmate:** #7032 -- Analizar traslado de anticipo de proveedor con varias aplicaciones a la misma factura el mismo día

# Proposal

## Why

El traslado de anticipos de proveedor (`abm/traslado_anticipo_proveedores`) deja aplicaciones sin
trasladar y genera traslados duplicados. En tepic-prod hay 3 anticipos con faltante ($43.901,31) y 8
con traslados de más ($69.453,43). Hay dos causas en el proceso actual:

1. `PROC_GEN_TRASL_ANT_PROV_JK3` marca como trasladadas **todas** las aplicaciones del anticipo
   (`UPDATE CUOTAS_PROVEEDORES ... WHERE COD_MOVIMIENTO_FONDO = <anticipo>`), no solo las de las filas
   seleccionadas. Si el usuario procesa una parte de las filas de un anticipo (la grilla es
   multiselección), el resto queda marcado sin traslado y no vuelve a aparecer.
2. Después de procesar, `BTN_PROCESAR` solo limpia la grilla en pantalla: el lote de selección
   (`SEMI_PAGOS_ANTIC_TRASL_PROV`, mismo `FILTRO`, `SELECCION = 1`) sigue vigente y el SP no vuelve a
   validar que las aplicaciones sigan libres, así que un segundo clic genera de nuevo los mismos
   traslados (5 pares en tepic-prod, mismo día y numeración consecutiva).

Además, contabilidad necesita ver los traslados mal realizados para decidir cómo corregirlos.

## What Changes

- `PROC_GEN_TRASL_ANT_PROV_JK3` (misma firma):
  - Recalcula cada fila seleccionada contra las aplicaciones que siguen sin traslado y descarta las
    que ya no tienen importe pendiente; si no queda nada para procesar, devuelve `RESULTADO = 0` con
    mensaje.
  - Marca `COD_MOVIMIENTO_TRAS_ANT` solo en las aplicaciones de las filas procesadas (anticipo +
    crédito de la factura + fecha de aplicación + sin traslado previo).
  - Al terminar, deja el lote sin filas seleccionadas, para que reprocesar el mismo `FILTRO` no
    genere nada.
- Formulario `abm/traslado_anticipo_proveedores`:
  - `BTN_PROCESAR`: tras un proceso exitoso vuelve a consultar la grilla (nuevo `FILTRO`) en vez de
    solo limpiarla; los errores se muestran con `BSAlert` (hoy usa `alert`).
  - `llenarGrilla()` (`FORM_SCRIPTS`): si la consulta no trae filas, vacía la grilla y el `FILTRO`
    (hoy deja las filas anteriores).
- Listado para contabilidad (`docs/`) de los traslados de anticipos de proveedor dobles o mal
  realizados en tepic-prod, clasificados, para que definan el arreglo.

Fuera de alcance:
- La corrección de los datos ya generados (otro change, con lo que defina contabilidad).
- El filtro de fechas de `PROC_GET_MOV_TRASL_ANTI` (hoy comentado; lo comparte
  `abm/gen_asiento_contra_anticipo`).
- La desimputación/reaplicación de facturas que deja vigente el traslado anterior (3 de los
  duplicados): se lista para contabilidad, pero el proceso se corrige aparte.
- El evento huérfano del control 111161025 (sin control en el formulario).

## Capabilities

### New Capabilities
- `traslado_anticipo_proveedores/traslado-anticipo-proveedor`: generación del traslado de anticipos
  de proveedor desde el formulario: qué se traslada, qué queda marcado y cómo se evita el
  reproceso.

### Modified Capabilities
<!-- Ninguna: no existe spec previa del formulario. -->

## Impact

- **Formulario:** `JK3-ADA/Forms/111161046-traslado_anticipo_proveedores/` (tomado), eventos
  existentes `eventos/111161046-111161028-CONTROL_FORM_111161028_CLICK.js` (`BTN_PROCESAR`) y
  `eventos/111161046-FORM_SCRIPTS.js`. Se editan los `.js` directamente (eventos ya existentes);
  sin cambios de controles ni columnas.
- **Tools MCP:** `compilar_y_previsualizar`; ningún `crear_control`/`modificar_control`.
- **BD:** sin cambios de esquema. Se modifica el procedure `PROC_GEN_TRASL_ANT_PROV_JK3`
  (`db-scripts/traslado_anticipo_proveedores/pendientes/PROC_GEN_TRASL_ANT_PROV_JK3.sql`, con
  respaldo previo en `rollback/`).
- **Consumidores (`JKMT_DONDE_SE_USA`):**
  - `PROC_GEN_TRASL_ANT_PROV_JK3` → webservice `PROC_GEN_TRASL_ANT_PROV_JK3` →
    `abm/traslado_anticipo_proveedores` (`BTN_PROCESAR`) — riesgo **MEDIO** (solo lógica interna,
    misma firma). Único consumidor.
  - `PROC_GET_MOV_TRASL_ANTI` no se modifica (lo usan también `abm/gen_asiento_contra_anticipo` vía
    `Get_Mov_Tras_Anti`).
- **Datos:** el listado se arma con consultas de solo lectura sobre tepic-prod (`firebird-clientes`).
- **Dependencias:** sin webservices nuevos; `dependencias.json` no cambia.
