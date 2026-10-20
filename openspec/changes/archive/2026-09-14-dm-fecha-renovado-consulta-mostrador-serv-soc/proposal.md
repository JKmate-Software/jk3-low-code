## Why

En `abm/ConsultaMostradorServiciosSociales`, el control `txtFechaUltimaRenovacion` muestra la fecha
de renovación cacheada en la tabla maestra `CONFIG_CUOTAS_PERIODICAS` (un snapshot del último
estado), no la fecha real de auditoría de cuándo se ejecutó la renovación. El desarrollador necesita
ver ese dato distinto — cuándo se ejecutó realmente el proceso de renovación más reciente, según el
historial `CONFIG_CUOTA_PER_RENOVA` — sin perder ni reemplazar lo que ya muestra
`txtFechaUltimaRenovacion`.

## What Changes

- Agregar un nuevo control `INPUT TEXT` (`ID = txtFechaRenovado`) a la ficha, ubicado a la izquierda
  de `txtFechaUltimaRenovacion`, mismo ancho (`RESPONSIVE = col-md-4`).
- Extender el procedure `CONS_CERTIFICADO_EXT` (ya invocado por el formulario con
  `@COD_CONFIGURACION`) agregando una columna de salida con la fecha/hora de la renovación más
  reciente registrada en `CONFIG_CUOTA_PER_RENOVA` para ese `COD_CONFIGURACION`, tomando
  `FECHA_HORA_REALIZO` de la fila con el `FECHA_HORA_REALIZO` más alto (no `FECHA_RENOVACION` ni
  `FECHA_PROXIMA_RENOVACION`, que son fechas de negocio de esa fila puntual, no de auditoría).
- Modificar `llenarcamposdet(COD_CONFIGURACION)` en `eventos/1000010134-FORM_SCRIPTS.js` para poblar
  `txtFechaRenovado` con ese nuevo campo del mismo dataset ya traído por `CONS_CERTIFICADO_EXT`,
  formateado `DD/MM/YYYY HH:mm` (a diferencia de `txtFechaUltimaRenovacion`, que solo muestra
  `DD/MM/YYYY` — este control conserva la hora por ser un dato de auditoría).
- Limpiar `txtFechaRenovado` en el mismo punto donde hoy se limpia `txtFechaUltimaRenovacion` al
  resetear la ficha (línea ~1216 del mismo archivo de eventos).

## Capabilities

### New Capabilities
- `consulta_mostrador_servicios_sociales/fecha-renovado-historial`: la ficha de consulta mostrador
  de servicios sociales debe mostrar la fecha/hora real de la renovación más reciente registrada en
  el historial de renovaciones (`CONFIG_CUOTA_PER_RENOVA`), distinta de la fecha cacheada que ya
  muestra `txtFechaUltimaRenovacion`.

### Modified Capabilities
(ninguna — no hay specs previas archivadas para este formulario)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/eventos/1000010134-FORM_SCRIPTS.js`
    (función `llenarcamposdet`, líneas ~578-579 y ~1216).
  - Estructura del formulario `1000010134-ConsultaMostradorServiciosSociales` (nuevo control
    `txtFechaRenovado`).
- **Tools MCP para el cambio estructural**: `crear_control` (nuevo control `txtFechaRenovado`,
  posicionado a la izquierda de `txtFechaUltimaRenovacion` vía `ORDEN`/`mover_control` según
  corresponda). El JS de `llenarcamposdet` se edita directo (evento ya existente). Cerrar el lote con
  `compilar_y_previsualizar` antes de dar el change por implementado.
- **Cambios de BD**: sí — `ALTER PROCEDURE CONS_CERTIFICADO_EXT` para agregar una columna de salida
  nueva (subselect contra `CONFIG_CUOTA_PER_RENOVA` ordenado por `FECHA_HORA_REALIZO DESC`). Es DDL
  sobre un objeto existente: el script se escribe en
  `db-scripts/ConsultaMostradorServiciosSociales/pendientes/` y espera confirmación explícita del
  desarrollador antes de aplicarse — no se ejecuta directo contra la base.
- **Impacto relevado con `JKMT_DONDE_SE_USA('CONS_CERTIFICADO_EXT', NULL, NULL, NULL)`** (dos
  consumidores del procedure que se modifica):
  - `abm/ConsultaMostradorServiciosSociales` → `FORM_SCRIPTS` — dentro de alcance de este change.
  - Reporte `Cr_Ficha_Cliente` (consume `SELECT * FROM CONS_CERTIFICADO_EXT(...)`) — riesgo BAJO:
    agregar una columna de salida al final es aditivo, Stimulsoft bindea por nombre. Confirmado con
    el desarrollador que **no requiere ningún cambio**; queda fuera de alcance sin tocarse.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — `CONS_CERTIFICADO_EXT` ya
  está declarado como dependencia de este formulario (`dependencias/webservices/CONS_CERTIFICADO_EXT.md`).
- **Alternativa descartada**: crear un webservice/procedure nuevo y dedicado en vez de extender
  `CONS_CERTIFICADO_EXT`, para no tocar un objeto compartido. Se descartó por el bajo riesgo relevado
  arriba y porque evita sumar un round-trip de red adicional en cada carga de la ficha.
