**Ticket JKmate:** #75507 -- Union del mayor del modulo detallado con el mayor de la contabilidad

## Why

En el Libro Mayor (`abm/mayor_contabilidad`) la columna "Nro. comprobante" sale vacía. Flores la
necesita para identificar qué comprobante generó cada movimiento, y en el ticket (mensaje 24691) se
comprometió completarla. La causa está en `LIST_REPORTE_MAYOR`: busca el comprobante con
`ASIENTOS_MODULOS.COD_ASIENTO = <cod. asiento contable>` (clave equivocada; la relación es
`COD_ASIENTO_CONTABLE`) y no mira `MOVIMIENTOS_FONDOS`. El SP es el mismo en DESARROLLO, el VCS,
Flores, Tepic y Plenitud. En 2026, en las bases de testing:

| Base | Asientos | Con comprobante hoy | Con la corrección (módulos + fondos) |
|---|---|---|---|
| flores-test | 9 059 | 0 | 5 041 + 3 455 |
| tepic-test | 208 195 | 11 058, **todos de otro asiento** | 115 451 + 92 741 |
| plenitud-test | 547 984 | 0 | 251 437 + 296 545 |

En Tepic el error es peor: hay `ASIENTOS_MODULOS.COD_ASIENTO` que coinciden por casualidad con
códigos de asiento contable y el listado muestra el comprobante de otro asiento.

## What Changes

- `LIST_REPORTE_MAYOR`, en sus dos ramas (`SALDOS_INCLUIDOS = 1` y la otra), completa
  `NRO_COMPROBANTE` con el comprobante que generó el asiento:
  1. `ASIENTOS_MODULOS` por `COD_ASIENTO_CONTABLE` (su `NRO_COMPROBANTE` o el de
     `COMPROBANTES_PROVEEDORES` asociado), y si no hay,
  2. `MOVIMIENTOS_FONDOS.NRO_COMPROBANTE` por `COD_ASIENTO_CONTABLE`.
  3. Asientos sin módulo ni fondos (manuales): `NULL`.
- Firma, columnas de salida, orden y saldos sin cambios.
- No se muestra el número de factura que cancela un pago (un pago puede cancelar varias): en un pago
  va el número del pago (orden de pago). El detalle sigue en el Mayor de Módulos Detallado.

## Capabilities

### New Capabilities
- `mayor_contabilidad/libro-mayor-comprobante-origen`: qué número de comprobante informa
  `LIST_REPORTE_MAYOR` por cada renglón del Libro Mayor.

### Modified Capabilities
- (ninguna)

## Impact

- **Código / formulario**: ningún cambio en `JK3-ADA/Forms/100841194-mayor_contabilidad/` (el JS ya
  muestra `NRO_COMPROBANTE`). Sin tools MCP de estructura ni compilación.
- **Base de datos**: `CREATE OR ALTER PROCEDURE LIST_REPORTE_MAYOR`, misma firma
  (`db-scripts/mayor_contabilidad/pendientes/list-reporte-mayor-nro-comprobante.sql`), con respaldo
  previo en `rollback/`. Sin cambios de esquema.
- **Dependencias**: ninguna nueva en `dependencias.json`.
- **Consumidores** (`JKMT_DONDE_SE_USA('LIST_REPORTE_MAYOR')`, cambio solo de lógica interna):
  - Webservice `ListarReporteLibroMayor` → formulario `abm/mayor_contabilidad` (`FORM_SCRIPTS`) y
    reportes `ReporteLibroMayorOriginal` y `ReporteLibroMayor6.1` (riesgo MEDIO): pasan a mostrar el
    comprobante.
  - Webservice `LIST_REPORTE_MAYOR_FMT` → SP `LIST_REPORTE_MAYOR_FMT` → reporte `sr_libro_mayor`
    (riesgo MEDIO): propaga `NRO_COMPROBANTE` tal cual.
  - Webservice `listarReporteMayor` → SP `LIST_REPORTE_MAYOR_FILTRO` → formulario `abm/libro_diario`
    y reportes `Sr_LibroDiario`, `Reporte5.1LibroDiario`, `ReporteOriginalLibroDiario`,
    `ReporteLibroMayor6.1`, `PruebaLibroMayorJon` (riesgo MEDIO, **sin efecto visible**):
    `LIST_REPORTE_MAYOR_FILTRO` no lee ni devuelve `NRO_COMPROBANTE`.
- **Clientes**: llega a Flores, Tepic y Plenitud por el repositorio de migraciones al archivar.
