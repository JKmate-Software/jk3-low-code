**Tarea JKmate:** #6927 -- Analizar cripta faltante en Inventario de Criptas por Jardines (859+4 vs 864) - TK 75347
**Ticket JKmate:** #75347 -- Error en reporte de Inventario de criptas por jardines

## Why

En el reporte "Inventario de Criptas por Jardines" la capacidad no cierra con vendidas + libres.
Pasa en todo jardín que tenga criptas en un estado permanente no disponible para la venta y sin contrato
vigente (RESERVAS ESPECIALES, PROPIEDAD OCUPADA, JURIDICO-OCUPADA, VENDEIDA A VERIFICAR MIG,
PROPIEDAD VENDIDA sin contrato). Esas criptas no se cuentan como libres (a propósito, desde el change
`2026-11-12-rg-inventario-libres-fecha-corte`) ni como vendidas, así que quedan fuera de las dos
columnas. Caso del cliente (23/11/2026): NAZARET tiene capacidad 864, con 859 vendidas y 4 libres. La que
falta es la parcela 1192052 (NAZARET-M-39, RESERVAS ESPECIALES, sin contrato). En tepic-prod, con corte a
hoy, son 466 criptas en 20 jardines. Definición del desarrollador: esas criptas van en Vendidas.

## What Changes

- `PROC_GET_INVENTARIO_MANZANA` cuenta en `VENDIDAS_TOTAL` (y en su desglose construidas / sin
  construir) toda cripta que no sea libre al corte. Así se cumple `CAPACIDAD_TOTAL = VENDIDAS_TOTAL +
  LIBRES_TOTAL` y `CONSTRUIDAS_TOTAL = VENDIDAS_CONSTRUIDAS + LIBRES_CONSTRUIDAS` en cualquier fecha de corte.
- La regla de libres al corte no cambia: sin contrato vigente al corte y con estado disponible, estado
  temporal o contrato posterior al corte.
- Sin cambio de firma: mismos parámetros y mismos campos de salida.
- En el reporte `reporteInventarioCriptasJardines`, la columna de vendidas pasa a titularse
  "Vendidas / No disponibles" (cambio manual del desarrollador; solo cambia el título).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `inventario_jardines/calculo-libres-manzana`: las vendidas pasan de "contrato vigente al corte" a
  "toda cripta que no es libre al corte", y se exige que capacidad = vendidas + libres.

## Impact

- **Código/formulario afectado**: SP `PROC_GET_INVENTARIO_MANZANA` (webservice
  `PROC_GET_INVENTARIO_MANZANA`), usado por el reporte `reporteInventarioCriptasJardines` y por el
  formulario `JK3-ADA/Forms/111741673-inventario_jardines` (`abm/inventario_jardines`).
- **Tools MCP**: ninguna de estructura. No se tocan controles, columnas ni eventos.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_INVENTARIO_MANZANA` en
  `db-scripts/inventario_jardines/pendientes/inventario-no-disponibles-en-vendidas.sql`, con respaldo en
  `rollback/`. Sin cambios de esquema.
- **Dependencias nuevas**: ninguna.
- **Consumidores del SP modificado** (`JKMT_DONDE_SE_USA('PROC_GET_INVENTARIO_MANZANA', NULL, NULL,
  NULL)` en DESARROLLO):
  - `abm/inventario_jardines`, control `btnExportar` (evento `BTNEXPORTAR_CLICK`), riesgo **MEDIO**:
    misma firma, solo cambia el valor de los campos de vendidas.
  - Reporte `reporteInventarioCriptasJardines`, riesgo **MEDIO**: es el consumidor objetivo del ajuste.
- **Efecto visible**: en los jardines con criptas no disponibles sin contrato, sube la cantidad de
  vendidas (con corte a hoy, por ejemplo: ROBLE +157, TULIPAN +138, JAZMIN +133, ALCATRAZ +19 y
  NAZARET +1). Los libres no cambian.
