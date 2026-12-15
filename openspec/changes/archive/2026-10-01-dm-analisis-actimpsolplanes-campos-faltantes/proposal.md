## Why

En el ABM `actualizacionImporteSolicitudesPlanes`, el botón `btnAnalisis` abre el modal
`modalAnalisis` con la grilla `GRILLA_ANALISIS`, que se llena con el resultado del webservice
`PROC_GET_ANAL_ACT_IMP_VAR`. Ese procedure ya calcula y devuelve 8 campos que la grilla no muestra
hoy: el porcentaje de variación neto de descuento (`PORC_VARIACION_GRAL`), los importes netos de
descuento (`IMPORTE_CON_DESC`, `IMPORTE_NUEVO_DESC`), los montos de descuento (`IMPORTE_DESCUENTO`,
`IMPORTE_DESCUENTO_NUEVO`) y tres fechas de renovación (`FECHA_RENOVACION`,
`FECHA_PROXIMA_RENOVACION`, `FECHA_ULTIMA_RENOVACION`). Sin estos campos, un usuario que analiza un
contrato con descuento ve `PORC_VARIACION` (bruto, sin descuento aplicado), que no refleja el
impacto real que va a sentir el cliente en su próxima cuota — puede llevar a una decisión de ajuste
de precio mal informada.

## What Changes

- Agregar 8 columnas nuevas a la grilla `GRILLA_ANALISIS` del modal `modalAnalisis`, mapeando campos
  que `PROC_GET_ANAL_ACT_IMP_VAR` ya devuelve pero que hoy no están mapeados a ninguna columna:
  `PORC_VARIACION_GRAL`, `IMPORTE_CON_DESC`, `IMPORTE_NUEVO_DESC`, `IMPORTE_DESCUENTO`,
  `IMPORTE_DESCUENTO_NUEVO`, `FECHA_RENOVACION`, `FECHA_PROXIMA_RENOVACION`,
  `FECHA_ULTIMA_RENOVACION`.
- Extender el evento `BTNANALISIS_CLICK` para formatear las 3 columnas de fecha nuevas
  (`FECHA_RENOVACION`, `FECHA_PROXIMA_RENOVACION`, `FECHA_ULTIMA_RENOVACION`) a `DD/MM/YYYY` antes de
  `FuncionesGrillas.llenarGrilla`, igual que ya se hace con `FECHA_INICIO` y
  `FECHA_HASTA_DESCUENTO`.

No breaking: no se quita ni renombra ninguna columna existente, no se modifica la firma de
`PROC_GET_ANAL_ACT_IMP_VAR`.

## Capabilities

### New Capabilities
- `actualizacion_importe_solicitudes_planes/analisis-campos-descuento-renovacion`: la grilla de
  análisis del modal `modalAnalisis` debe mostrar, además de los campos ya existentes, la variación
  neta de descuento y las fechas de renovación de cada contrato analizado.

### Modified Capabilities
(ninguna — no hay spec previo para el modal de análisis de este formulario)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1115810223-actualizacionImporteSolicitudesPlanes`
  — control `GRILLA_ANALISIS` (dentro de `modalAnalisis`, `COD_PROCESO_SISTEMA_CONTROL: 111749332`)
  y evento `eventos/1115810223-11158732-BTNANALISIS_CLICK.js`.
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla` (8 llamadas, una por columna
  nueva) sobre `GRILLA_ANALISIS`, seguido de `compilar_y_previsualizar` para regenerar `form.html`.
  El código de `BTNANALISIS_CLICK.js` se edita directo (evento ya existente).
- **Cambios de BD**: sin cambios de esquema. `PROC_GET_ANAL_ACT_IMP_VAR` ya devuelve los 8 campos —
  no hace falta tocar el procedure ni ningún objeto de base.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — `PROC_GET_ANAL_ACT_IMP_VAR` ya
  está linkeado como dependencia del formulario.

**Fuera de alcance** (no forma parte de este change):
- Decidir si `PORC_VARIACION_GRAL` reemplaza a `PORC_VARIACION` o si conviven ambas columnas — se
  agregan ambas; la decisión de cuál usar en la práctica queda para el usuario de negocio.
- Bug preexistente detectado de paso: la columna `CANT_BAJAS_ULT_ANIO` está duplicada en
  `GRILLA_ANALISIS` (IDs `CONTROL_GRID_111749333_10` "Cantidad bajas" y
  `CONTROL_GRID_111749333_14` "cantidad bajas ultimo año", mismo `CAMPO`). No relacionado a los
  campos faltantes de este change — no se resuelve acá salvo pedido explícito.
