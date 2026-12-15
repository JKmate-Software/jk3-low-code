**Tarea JKmate:** #6234 -- Reporte JK3 "Orden de Servicio al Prestador" (Colombia) - SP PROC_REP_ORDEN_SERV_PRESTADOR_CO + reporte Stimulsoft
**Ticket JKmate:** #74541

## Why

El reporte Delphi `TQROrdenServicioColombia` ("Orden Servicio al Prestador") todavía no existe en JK3. Hay que migrarlo:
un SP que arme el contenido completo de la orden y un Reporte Web Stimulsoft que lo imprima igual que los PDF de
referencia (órdenes 01209583 y 01209599, en `workspace/Orden de Servicio al Prestador/`).

## What Changes

- Nuevo stored procedure `PROC_REP_ORD_SERV_PRESTADOR_CO(COD_COMPROBANTE_PROVEEDOR INTEGER, FILTRO INTEGER)`.
  - **Nota de naming:** la tarea lo nombra `PROC_REP_ORDEN_SERV_PRESTADOR_CO`, pero ese nombre tiene 32 caracteres
    y Firebird 3.0.11 admite como máximo 31. El desarrollador eligió `PROC_REP_ORD_SERV_PRESTADOR_CO` (30 caracteres).
  - Filtra por una orden puntual o por un lote de órdenes cargado en `TABLA_TEMPORAL_FILTRO` (lo arma quien invoca el reporte).
  - Reutiliza, sin modificarlos, `LIST_SERV_SEPELIO_PRESTADOR_ART`, `PROC_GET_DATOS_SERVICIO_CALLE` y
    `PROC_GET_EXTINTOS_SERV_SEPELIO`.
  - Devuelve una fila por cada par de artículos (`DETALLE_IZQ`/`DETALLE_DER`), con la cabecera repetida en cada fila y
    el `TOTAL` ya calculado.
- Nuevo webservice `PROC_REP_ORD_SERV_PRESTADOR_CO` expuesto desde el SP. Lo da de alta el desarrollador a mano en el
  IDE JK3, porque no hay ningún formulario al que linkearlo.
- Nuevo Reporte Web Stimulsoft que el desarrollador crea y diseña en el IDE, clonado de `CR_OrdenDeCompra`
  (`COD_REPORTE_WEB` 11112131). Usa como datasets `PROC_GET_EMPRESA_REPORT` y `PROC_REP_ORD_SERV_PRESTADOR_CO`, se agrupa
  por `COD_COMP_PROV` e imprime una orden por página.
- Revisión del JSON del reporte terminado contra las specs y los PDF de referencia.

## Capabilities

### New Capabilities
- `orden_serv_prestador_co/orden-servicio-prestador`: contenido (SP) e impresión (Reporte Web) de la Orden de Servicio
  al Prestador para Colombia.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado:** ningún formulario. Se crea un Reporte Web nuevo en `JK3-ADA/Reportes/` (el nombre lo
  define el desarrollador al crearlo en el IDE). El reporte molde `CR_OrdenDeCompra` (11112131) solo se clona y no se modifica.
- **Tools MCP:** `listar_webservices_del_reporte`, `consultar_webservice_por_nombre` y `agregar_webservice_reporte` para
  asignar los datasets si el desarrollador no lo hace desde el IDE. `obtener_json_reporte` para revisar el diseño
  terminado. `query_database` para la verificación (solo lectura). `crear_webservice_desde_procedure` **no** se usa,
  porque exige un formulario.
- **Cambios de BD:** un SP nuevo, `PROC_REP_ORD_SERV_PRESTADOR_CO`. El script va en
  `db-scripts/orden_serv_prestador_co/pendientes/` y se ejecuta solo con confirmación explícita. No hay cambios de
  esquema en tablas ni se modifican SP existentes: los tres SP reutilizados quedan intactos, así que no hay
  consumidores previos que medir.
- **Dependencias:** no hay `dependencias.json` que actualizar porque no participa ningún formulario. El reporte declara
  como datasets los webservices `PROC_GET_EMPRESA_REPORT` (ya existe, 111121067) y `PROC_REP_ORD_SERV_PRESTADOR_CO` (nuevo).
