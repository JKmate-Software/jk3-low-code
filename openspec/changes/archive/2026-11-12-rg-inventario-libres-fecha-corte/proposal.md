**Tarea JKmate:** #6771 -- Corregir libres a fecha de corte en Inventario de Criptas por Jardines (PROC_GET_INVENTARIO_MANZANA)
**Ticket JKmate:** #75347 -- Error en reporte de Inventario de criptas por jardines

## Why

El reporte "Inventario de Criptas por Jardines" ignora la fecha de corte en las columnas de libres.
Con corte al 31/10, el jardín ETERNIDAD (Tepic) muestra menos libres que capacidad, aunque al 31/10 no
había nada vendido: le restan las ventas y capturas de noviembre. El change
`2026-09-14-rg-fix-calculo-libres-inventario-manzana` pasó los libres a contarse por el estado
**actual** de la parcela (correcto para excluir ~470 parcelas no vendibles sin contrato), pero perdió la
fecha de corte. Análisis completo: `docs/explorations/75347-inventario-criptas-corte-validacion.md`.

## What Changes

- Modificar `PROC_GET_INVENTARIO_MANZANA` para que `LIBRES_TOTAL`, `LIBRES_CONSTRUIDAS` y
  `LIBRES_SIN_CONSTRUIR` reflejen la situación **a `P_FECHA_CORTE`**: una parcela es libre al corte si
  no tiene contrato vigente al corte y además (a) su estado actual es disponible para la venta, (b) su
  estado actual es temporal (`ESTADOS_PARCELA.PERMANENTE = 0`, p. ej. RESERVADA VENTA por un
  precontrato) o (c) tiene un contrato con fecha posterior al corte.
- Se siguen excluyendo de libres las parcelas en estados permanentes no vendibles sin contrato
  (ocupadas o migradas sin contrato, jurídicas, reservas especiales).
- Sin cambio de firma: mismos parámetros y mismos campos de salida. `CAPACIDAD_TOTAL`,
  `VENDIDAS_*` y `CONSTRUIDAS_TOTAL` no cambian.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `inventario_jardines/calculo-libres-manzana`: el cálculo de libres pasa de "estado actual de la
  parcela" a "situación a la fecha de corte", sin dejar de excluir los estados permanentes no
  vendibles.

## Impact

- **Código/formulario afectado**: SP `PROC_GET_INVENTARIO_MANZANA` (webservice
  `PROC_GET_INVENTARIO_MANZANA`), usado por el reporte `reporteInventarioCriptasJardines` y por el
  formulario `JK3-ADA/Forms/111741673-inventario_jardines` (`abm/inventario_jardines`).
- **Tools MCP**: ninguna de estructura. No se tocan controles, columnas ni eventos.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_INVENTARIO_MANZANA` en
  `db-scripts/inventario_jardines/pendientes/inventario-libres-fecha-corte.sql`, con respaldo en
  `rollback/`. Sin cambios de esquema.
- **Dependencias nuevas**: ninguna.
- **Consumidores del SP modificado** (`JKMT_DONDE_SE_USA('PROC_GET_INVENTARIO_MANZANA', ...)` en
  DESARROLLO):
  - `abm/inventario_jardines`, control `btnExportar` (evento `BTNEXPORTAR_CLICK`), riesgo **MEDIO**:
    misma firma, cambia solo el valor de los campos de libres.
  - Reporte `reporteInventarioCriptasJardines`, riesgo **MEDIO**: es el consumidor objetivo del fix.
- **Sincronía entre bases**: el fix del 14/09 se había aplicado solo en Tepic. El 2026-11-12 el
  desarrollador copió a DESARROLLO la versión de Tepic producción (libres por estado actual), así que
  este change parte de la misma versión en las dos bases y llega a los clientes por el repositorio de
  migraciones al archivar.
