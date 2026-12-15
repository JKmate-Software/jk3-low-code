**Tarea JKmate:** #5998 -- Corregir calculo de libres en reporte Inventario de Criptas por Jardines (PROC_GET_INVENTARIO_MANZANA)

## Why

El reporte "Inventario de Criptas por Jardines" (reporteInventarioCriptasJardines,
formulario `abm/inventario_jardines`) calcula las criptas "libres para la venta" restando
aritméticamente vendidas contra capacidad total, en vez de consultar el estado real de la
parcela. Esto infla el conteo de libres: en el jardín ALCATRAZ (Tepic) el reporte mostró 26
libres cuando la cifra real, verificada manualmente y contra el formulario "Consulta de
Parcelas", es 7. El bug es transversal a todos los jardines del reporte.

## What Changes

- Modificar `PROC_GET_INVENTARIO_MANZANA` (COD_METODO_WEBSERVICE=111741850) para que
  `LIBRES_TOTAL` / `LIBRES_CONSTRUIDAS` / `LIBRES_SIN_CONSTRUIR` se calculen a partir del
  estado real de la parcela (`ESTADOS_PARCELA.DISPONIBLE_VENTA = 1`, vía join
  `PARCELA.COD_ESTADO = ESTADOS_PARCELA.COD_ESTADO_PARCELA`), con el mismo criterio que ya
  usa correctamente `LIST_CONSULTA_PARCELAS`, en lugar de por resta aritmética
  (`CAPACIDAD_TOTAL - VENDIDAS_TOTAL`) contra `CONTRATOS`/`CONTRATOS_PARCELAS`.
- No cambia la firma del SP (mismos parámetros de entrada y mismos campos de salida) — solo
  la lógica interna de cómo se calculan los campos de "libres".

## Capabilities

### New Capabilities
- `inventario_jardines/calculo-libres-manzana`: cálculo correcto de criptas libres por
  manzana/jardín en el reporte de inventario, basado en el estado real de la parcela en vez
  de una resta aritmética contra contratos vigentes.

### Modified Capabilities
(ninguna — no existe spec previo para `inventario_jardines`; ver "New Capabilities")

## Impact

- **Código/objeto afectado**: `PROC_GET_INVENTARIO_MANZANA` (stored procedure Firebird,
  también expuesto como webservice `COD_METODO_WEBSERVICE=111741850`), consumido por el
  reporte `reporteInventarioCriptasJardines` (COD_REPORTE_WEB=11174198) del formulario
  `abm/inventario_jardines`.
- **Tools MCP**: ninguna tool de estructura de formulario (no se toca `form.json`/controles/
  columnas) — el cambio es puramente de lógica SQL dentro del SP.
- **Cambios de BD**: sí — se modifica el cuerpo de un stored procedure existente
  (`PROC_GET_INVENTARIO_MANZANA`). Se escribe como script en
  `db-scripts/inventario_jardines/pendientes/` y requiere confirmación explícita del
  desarrollador antes de aplicarse (ver `db-scripts/README.md`).
- **Dependencias nuevas**: ninguna — no se linkea ningún webservice/browser/reporte nuevo al
  formulario.
- **Consumidores existentes del SP modificado** (`JKMT_DONDE_SE_USA('PROC_GET_INVENTARIO_MANZANA', ...)`):
  - `abm/inventario_jardines`, control `btnExportar` (evento `BTNEXPORTAR_CLICK`) — riesgo
    MEDIO: llama al SP directo con los mismos parámetros (`P_COD_MANZANA`, `P_FECHA_CORTE`);
    el cambio es solo lógica interna, misma firma, por lo que el export usará el nuevo
    cálculo de libres sin requerir ajustes en el JS del evento.
  - Reporte `reporteInventarioCriptasJardines` — riesgo MEDIO: es el consumidor objetivo de
    este fix; misma firma, cambia únicamente el valor calculado de libres (el efecto
    esperado del change).
