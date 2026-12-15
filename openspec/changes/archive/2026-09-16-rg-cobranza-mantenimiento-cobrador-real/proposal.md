## Why

El reporte "Cobranza de Mantenimiento" (`abm/cobranza_mantenimiento`, procedure
`PROC_LIST_COBROS_MANTENIMIENTO`) desglosa en varias filas un cobro que en realidad es un único pago
(hasta 26 cuotas por comprobante en un mes), y atribuye cada cobro al cobrador de la ruta/zona
configurada en el cliente en lugar de a quien realmente tiene asignada la serie del comprobante con
la que se cobró — por eso un cobro de la serie de un cobrador aparece atribuido a otro, y filtrar por
el cobrador real de esa serie no devuelve nada. Además, cuando no se filtra por cobrador el reporte
mezcla en un solo listado los cobros de cobradores de mantenimiento con los de caja/funeraria/panteón,
cuando el cliente necesita poder ver cada universo por separado (hoy lo resuelve armando el reporte
dos veces por fuera, con un Excel).

## What Changes

- Agrupar el listado por comprobante (`NRO_COMPROBANTE`) sumando Importe y Descuento de todas las
  cuotas que ese comprobante cubre, en vez de una fila por cuota.
- **BREAKING**: reemplazar la resolución del Cobrador (columna de salida y filtro
  `FILTRO_COBRADOR`) — hoy sale de la zona/ruta configurada en el cliente
  (`CONFIG_CUOTAS_PERIODICAS → MEDIOS_COBROS → ZONA_COBRANZA`) — por la cadena real de asignación de
  folios (`MOVIMIENTOS_FONDOS → ASIGNACIONES_COMP_NO_EMITIDOS (vigente) → RECEPTORES → COBRADORES`),
  que identifica a quién le pertenece el comprobante puntual con el que se cobró.
- **BREAKING**: cambiar el comportamiento por defecto cuando no se selecciona Cobrador — antes
  mostraba todos los cobros mezclados (cobradores + caja/funeraria/panteón); ahora muestra solo los
  cobros sin cobrador de mantenimiento resuelto (caja/funeraria/panteón). Para ver los cobros de un
  cobrador puntual, hay que seleccionarlo explícitamente en el filtro (sin cambios en el formulario:
  el filtro de Cobrador ya existe).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `cobranza_mantenimiento/listado-cobros-mantenimiento`: cambia la granularidad de fila (una por
  comprobante, no por cuota), la fuente de resolución del Cobrador (folio asignado real en vez de
  zona/ruta del cliente) y el comportamiento por defecto del filtro de Cobrador (caja/otros en vez
  de todos mezclados).

## Impact

- **Código/formulario afectado**:
  - `PROC_LIST_COBROS_MANTENIMIENTO` (stored procedure Firebird) — único objeto de código que
    cambia. Mismos parámetros de entrada (`FECHA_DESDE`, `FECHA_HASTA`, `FILTRO_SUCURSAL`,
    `FILTRO_COBRADOR`) y mismos campos de `RETURNS` (sin agregar/quitar columnas) — cambio de lógica
    interna, misma firma.
  - `JK3-ADA/Forms/111741702-cobranza_mantenimiento/` (formulario `abm/cobranza_mantenimiento`): sin
    cambios de controles ni de eventos — el botón ya manda `FILTRO_COBRADOR`/`FILTRO_SUCURSAL` solo
    si tienen valor, lo cual sigue siendo compatible con la nueva lógica.
  - Reporte `reporteCobranzaMantenimientoTepic` (Stimulsoft): sin cambios de campos ni de diseño para
    este change (los puntos de layout del reclamo original ya los resolvió el desarrollador aparte).
- **Tools MCP**: ninguna tool de estructura de formulario/reporte — el cambio es exclusivamente el
  cuerpo del stored procedure.
- **Cambios de BD**: modificación (`CREATE OR ALTER PROCEDURE`) de `PROC_LIST_COBROS_MANTENIMIENTO`,
  sin cambio de firma. No se crean tablas ni campos nuevos — se reutilizan `ASIGNACIONES_COMP_NO_EMITIDOS`,
  `RECEPTORES` y `COBRADORES`, ya existentes. Script a preparar en
  `db-scripts/cobranza_mantenimiento/pendientes/` según protocolo del repo, pendiente de confirmación
  explícita del desarrollador antes de aplicarse.
- **Dependencias nuevas**: ninguna — mismo webservice (`PROC_LIST_COBROS_MANTENIMIENTO`), mismo
  reporte, no se linkea ningún objeto nuevo al formulario.
- **Impacto por consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_LIST_COBROS_MANTENIMIENTO', NULL, NULL, NULL)`,
  confirmado por el desarrollador): un único consumidor, el webservice `PROC_LIST_COBROS_MANTENIMIENTO`
  usado por el reporte `reporteCobranzaMantenimientoTepic` del formulario `abm/cobranza_mantenimiento`.
  Riesgo **MEDIO** (lógica interna, misma firma) — sin otros formularios/reportes afectados.
