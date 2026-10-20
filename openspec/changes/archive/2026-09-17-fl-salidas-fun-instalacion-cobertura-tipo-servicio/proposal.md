**Tarea JKmate:** #6046 -- Agregar columnas Nombre de Cobertura y Tipo de Servicio en grilla de Salidas Funeraria Instalación

## Why

En el listado `abm/salidasFunerariaInstalacion` (pantalla TV de instalaciones), quien opera necesita
ver de un vistazo el nombre de la cobertura del servicio y el tipo de servicio, sin tener que abrir
el registro del servicio en otra pantalla.

## What Changes

- `PROC_GET_SALIDAS_FUN_DIA_INST` agrega dos columnas de salida nuevas, en ambos branches del
  `UNION ALL` (Instalación y Sin coordinación):
  - `NOMBRE_COBERTURA`: nombre de la cobertura del servicio, resuelto vía
    `SERVICIO_SEPELIO_ARTICULOS`/`COBERTURA` (primer artículo no anulado del servicio que tenga
    cobertura asignada).
  - `NOMBRE_TIPO_SERVICIO`: nombre del tipo de servicio, resuelto vía
    `SERVICIO_SEPELIO.COD_TIPO_SERVICIO` -> `TIPO_SERVICIO.DESCRIPCION`.
- El listado custom del formulario (`sfPintarFilas`, evento
  `eventos/1125813954-FORM_SCRIPTS.js`, dentro del control HTMLBOX `CONTROL_FORM_11258217`) agrega
  dos columnas nuevas a cada fila renderizada con esos dos valores. Este listado no es un DataGrid
  nativo de JK3 sino HTML armado a mano con CSS Grid (`--sf-grid-cols`), así que el cambio es edición
  directa del `.js`/las reglas CSS existentes, no las tools `agregar_columna_grilla`/
  `modificar_columna_grilla`.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `salidas_funeraria_instalacion/listado-salidas-por-instalacion`: el listado de instalaciones ya no
  muestra solo hora, extinto, vehículo/empleado y destino — ahora también muestra el nombre de la
  cobertura del servicio y el nombre del tipo de servicio.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/`
  - Evento `eventos/1125813954-FORM_SCRIPTS.js` (función `sfPintarFilas`): agrega el renderizado de
    los dos campos nuevos por fila — edición directa del `.js` existente (evento ya existe).
  - Control HTMLBOX `CONTROL_FORM_11258217` (contiene el CSS `--sf-grid-cols`/`.sf-fila-grid` del
    listado, en `form.html`/`form.json`): ajustar `grid-template-columns` para las dos columnas
    nuevas, en el layout de escritorio y en el breakpoint responsive existente — vía
    `modificar_control` (MCP), nunca editando `form.html` a mano.
- **Tools MCP**: `modificar_control` sobre `CONTROL_FORM_11258217` para el CSS del grid. No aplica
  `agregar_columna_grilla`/`modificar_columna_grilla` porque este listado no usa un control de grilla
  nativo.
- **Cambios de BD**: sí — `PROC_GET_SALIDAS_FUN_DIA_INST` (procedure existente) agrega dos columnas
  nuevas al `RETURNS` (`NOMBRE_COBERTURA VARCHAR`, `NOMBRE_TIPO_SERVICIO VARCHAR`) y las resuelve en
  ambos branches del `UNION ALL`. No se quita ni renombra ninguna columna existente.
- **Dependencias nuevas a declarar**: ninguna (el webservice `PROC_GET_SALIDAS_FUN_DIA_INST` ya está
  linkeado al formulario).
- **Consumidores existentes de `PROC_GET_SALIDAS_FUN_DIA_INST`** (`JKMT_DONDE_SE_USA`): el único
  consumidor es el propio formulario `abm/salidasFunerariaInstalacion` (evento `FORM_SCRIPTS`).
  Riesgo **BAJO**: la modificación solo agrega columnas de salida nuevas, no quita/renombra/cambia
  tipo de ninguna columna existente.
