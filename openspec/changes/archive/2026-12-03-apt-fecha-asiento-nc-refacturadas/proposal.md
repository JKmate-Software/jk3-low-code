**Tarea JKmate:** sin tarea informada (completar si existe)
**Ticket JKmate:** #72215 -- Reportes Fiscales - ISR (mismo ticket que #6957, #6979 y #7013)

# Proposal

## Why

Las NC de reemplazo de las tareas #6957 (NC con importe doble) y #6979 (NC por descuento sin prorrateo)
quedaron fechadas el día en que se reemitieron, el 25/11/2026 y el 26/11/2026. Su asiento contable sigue
en el mes del descuento original (enero a noviembre de 2026). Todo lo que filtra comprobantes por
`COMPROBANTES.FECHA` toma esas NC en noviembre y no en el mes al que pertenecen. Hay que fecharlas con la
fecha de su asiento.

Estado en tepic-prod, consultado el 2026-12-03 (solo lectura):

| Origen | NC de reemplazo | `FECHA` hoy | Fecha del asiento | `FECHA_CONTABLE` ≠ asiento | Timbradas |
|---|---|---|---|---|---|
| #6957 (`TEPIC_NCDOBLES_REHACER`) | 1.787 | 25/11/2026 | 12/01 a 06/08/2026 | 331 | 1.787 |
| #6979 (`TEPIC_NCDESC_REHACER`) | 1.782 | 26/11/2026 (1.780), 04/03 y 29/11 (1 cada una) | 02/01 a 12/11/2026 | 2 | 1.782 |

## What Changes

Corrección de datos en tepic-prod. No cambia formularios ni SPs.

- En las 3.569 NC de reemplazo vigentes, `COMPROBANTES.FECHA` y `COMPROBANTES.FECHA_CONTABLE` pasan a ser
  `ASIENTOS.FECHA` del asiento contable de la NC (`COD_ASIENTO_CONTABLE` de la tabla de traza).
- Antes del cambio se respalda la fecha actual de cada NC en una tabla `TMP_`, que sirve de rollback.
- **El CFDI no se toca:** las NC ya están timbradas. El XML conserva la fecha de emisión real (25 y
  26/11/2026), porque el SAT no timbra un CFDI con fecha atrasada. La diferencia entre la fecha del sistema
  y la del CFDI es una decisión tomada por el desarrollador.

## Capabilities

### New Capabilities

Ninguna: es una corrección de datos puntual (`skip_specs: true`, igual que #6957, #6979 y #7013).

### Modified Capabilities

Ninguna.

## Impact

- **Formularios:** ninguno se modifica. Las NC corregidas se ven en `abm/imputyfacturacion` (proceso
  1111111704) y en la consulta de comprobantes con la fecha nueva.
- **Tools MCP de estructura:** no aplica.
- **Base de datos:** tepic-prod, con `firebird-clientes`, con ok puntual del desarrollador.
  - Sin cambios de esquema productivo.
  - **Objeto nuevo descartable:** la tabla de respaldo `TMP_FNC_FECHA_BKP`. Se anota en
    `openspec/changes/apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`.
  - **Datos:** `FECHA` y `FECHA_CONTABLE` de 3.569 filas de `COMPROBANTES`. Los triggers de update de
    `COMPROBANTES` (`TR_COMPROBANTES_UPD`, `TR_COMPROBANTES_AU`) no reaccionan a la fecha.
  - `ASIENTOS`, `DET_ASIENTOS`, `ASIENTOS_MODULOS`, `CUOTAS` y `TIMBRADOS_XML_WS` no se tocan.
- **Scripts:** `db-scripts/TEPIC_NC_FECHA_ASIENTO/otras-bases/`. Son de una base de cliente, así que
  quedan fuera del flujo de `pendientes/`.
- **Dependencias (`dependencias.json`):** ninguna.
- **Efectos a revisar:** los reportes que filtran por `COMPROBANTES.FECHA` (libro de ventas, ISR, DIOT y
  similares) van a mover estas NC de noviembre a su mes de origen. Si alguno de esos períodos ya se
  declaró, la diferencia la evalúa la contadora.
- **Fuera de alcance:**
  - retimbrar o modificar el CFDI;
  - las NC originales canceladas y las intermedias de la segunda reemisión de la #6957;
  - el circuito que generó las NC y los SPs `TMP_NCP_REFACTURAR` / `JKMT_REGENERAR_NC_DOBLES_MALAS`
    (ya no quedan NC por refacturar);
  - los asientos de ajuste de la #7013.
