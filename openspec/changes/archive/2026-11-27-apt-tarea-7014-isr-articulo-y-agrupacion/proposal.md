**Tarea JKmate:** #7014 -- ISR: mostrar COD_ARTICULO y descripción en columnas TIPO_CONTRATO y CATEGORIA (como Intelisis)
**Ticket JKmate:** #72215 -- Reportes Fiscales - ISR

# Proposal

## Why

En el reporte de ISR (`PROC_CONSULTA_ISR_TEPIC`), `TIPO_CONTRATO` muestra el tipo de propuesta
("Necesidad Inmediata") y `CATEGORIA` el tipo de contrato o, en ventas migradas, el tipo de cliente de
Intelisis (`MIG_CONTRATO.VICSFTIPOCLIENTE`). El Excel de Intelisis muestra en esas columnas el
**artículo** del contrato (`SERV-0007`) y su **agrupación** ("SERVICIOS FUNERARIOS"). Así el reporte no
se puede comparar columna a columna con Intelisis.

La agrupación de Intelisis es la de JakeMate: `ARTICULOS` -> `SUBGRUPOS.COD_AGRUPACION` ->
`AGRUPACIONES.DESCRIPCION`. Comparado contra la carga del Excel (`TMP_ISR_INTELSIS`, tepic-prod,
2026-11-27): las combinaciones artículo / categoría coinciden todas. La tarea pedía la descripción del
artículo; el desarrollador corrigió que es la agrupación (2026-11-27).

## What Changes

- **`PROC_CONSULTA_ISR_TEPIC` (cambio r), para todas las ventas (migradas y desde 2026):**
  - `TIPO_CONTRATO`: los artículos del comprobante del contrato (`DET_COMPROBANTES`), sin repetir,
    ordenados por código y separados por ", ". Decisión del desarrollador: si el comprobante tiene
    varios artículos, se concatenan.
  - `CATEGORIA`: las agrupaciones de esos artículos, sin repetir, en el orden de su primer artículo.
  - Las dos columnas pasan de `VARCHAR(50)` a `VARCHAR(1000)`.
  - Deja de informarse el tipo de propuesta, el tipo de contrato y `VICSFTIPOCLIENTE` en esas columnas.
    El tipo de cliente sigue en `TIPO_CLIENTE` (`CAT_CLIENTES`), sin cambios.
- Mismas filas, mismos importes y resto de columnas sin cambios.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `proc_consulta_isr_tepic/consulta-isr`: requirement nuevo "Artículo y agrupación del contrato".

## Impact

- **Código/formulario afectado:** ninguno de `JK3-ADA/Forms/`. El panel 913 "ISR" muestra las columnas
  nuevas sin cambios de código.
- **Tools MCP para cambio estructural:** no aplica.
- **Cambios de BD (tepic-prod, `firebird-clientes`, `base: "tepic-prod"`):** sin cambios de esquema.
  - `CREATE OR ALTER PROCEDURE PROC_CONSULTA_ISR_TEPIC` (excepción de trabajo directo en tepic-prod):
    `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7014-isr-articulo-y-agrupacion-01-sp.sql`,
    con su rollback previo.
- **Consumidores de `PROC_CONSULTA_ISR_TEPIC`:** `JKMT_DONDE_SE_USA('PROC_CONSULTA_ISR_TEPIC', NULL,
  NULL, NULL)` no devuelve ninguno (DESARROLLO, 2026-11-27; tepic-prod, 2026-11-27 en la tarea 7008),
  pero esa función no detecta el panel 913 "ISR" ni su webservice 111741876, que sí usan el SP.
  - Panel 913 "ISR" / webservice 111741876 (riesgo ALTO): cambia el tipo de dos campos de resultado
    (`VARCHAR(50)` -> `VARCHAR(1000)`) y su contenido. Hay que verificar que el panel y la exportación
    a Excel los muestren completos.
  - Comparaciones o planillas armadas sobre el valor anterior de `TIPO_CONTRATO` / `CATEGORIA` (p. ej.
    `TMP_ISR_V2_JK`) dejan de coincidir: son temporales del cruce.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
