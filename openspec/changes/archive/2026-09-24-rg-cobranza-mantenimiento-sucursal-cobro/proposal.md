## Why

El filtro de Sucursal del reporte "Cobranza de Mantenimiento" (`abm/cobranza_mantenimiento`,
procedure `PROC_LIST_COBROS_MANTENIMIENTO`) filtra por la sucursal del **contrato**
(`CONFIG_CUOTAS_PERIODICAS.COD_SUCURSAL`) y no por la sucursal **donde se cobró**. Por eso, al
filtrar por "Centro" aparecen cobros hechos en Fresnos (ej. `R-0002-00007182` y `R-0002-00007204`
del 17/09/2026, contrato de Centro, cobrados con "Recibo FR CAJA"), y al filtrar por "Parque"
aparecen cobros hechos en Centro. El cliente necesita conciliar la cobranza por la sucursal en la
que efectivamente se recibió el pago.

## What Changes

- **BREAKING**: el filtro `FILTRO_SUCURSAL` de `PROC_LIST_COBROS_MANTENIMIENTO` pasa a filtrar por la
  sucursal donde se realizó el cobro, resuelta vía `MOVIMIENTOS_FONDOS.COD_TIPO_COMPROBANTE` →
  `TIPOS_COMPROBANTES.COD_SUCURSAL`, en lugar de la sucursal del contrato
  (`CONFIG_CUOTAS_PERIODICAS.COD_SUCURSAL`). Aplica tanto al listado como a la totalización general.
- Se reestructura internamente el procedure para recorrer los cobros del período
  (`MOVIMIENTOS_FONDOS`) en vez de recorrer todos los contratos, ya que el filtro de sucursal deja de
  poder aplicarse a nivel contrato.
- Se mantiene sin cambios todo lo resuelto en `rg-cobranza-mantenimiento-cobrador-real`: una fila por
  comprobante, Cobrador real vía asignación de folios, "Caja y otros" por defecto, encabezados,
  formato de importes, Medio de Cobro/Zona y Gestión Cobrador.
- Fuera de este change: la restricción del combo de Cobrador a cobradores ACTIVOS (observación 1 del
  cliente) ya fue resuelta por el desarrollador por fuera de este change.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `cobranza_mantenimiento/listado-cobros-mantenimiento`: el filtro por Sucursal pasa a significar
  "sucursal donde se cobró" (sucursal del tipo de comprobante del cobro) en vez de "sucursal del
  contrato".

## Impact

- **Código/formulario afectado**:
  - `PROC_LIST_COBROS_MANTENIMIENTO` (stored procedure Firebird): único objeto que cambia. Misma
    firma (`FECHA_DESDE`, `FECHA_HASTA`, `FILTRO_SUCURSAL`, `FILTRO_COBRADOR`) y mismos campos de
    `RETURNS`; cambia solo la lógica interna.
  - `JK3-ADA/Forms/111741702-cobranza_mantenimiento/` (formulario `abm/cobranza_mantenimiento`): sin
    cambios de controles ni eventos. El combo `FLTR_COBRANZA_MTTO_SUCURSAL` ya envía `COD_SUCURSAL`,
    que sigue siendo el mismo dominio (`SUCURSALES.COD_SUCURSAL`).
  - Reporte `reporteCobranzaMantenimientoTepic`: sin cambios de campos ni diseño.
- **Tools MCP**: ninguna tool de estructura de formulario/reporte.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_LIST_COBROS_MANTENIMIENTO`, sin cambio de
  firma y sin cambios de esquema (se reutiliza `TIPOS_COMPROBANTES.COD_SUCURSAL`, ya existente).
  Script en `db-scripts/cobranza_mantenimiento/pendientes/`, pendiente de confirmación explícita del
  desarrollador antes de aplicarse.
- **Dependencias nuevas**: ninguna para `dependencias/dependencias.json`.
- **Impacto por consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_LIST_COBROS_MANTENIMIENTO', NULL, NULL, NULL)`):
  un único consumidor, el webservice `PROC_LIST_COBROS_MANTENIMIENTO` usado por el reporte
  `reporteCobranzaMantenimientoTepic` (formulario `abm/cobranza_mantenimiento`). Riesgo **MEDIO**
  (misma firma, cambia la lógica interna y el significado del filtro de Sucursal). Sin otros
  formularios/reportes afectados.
