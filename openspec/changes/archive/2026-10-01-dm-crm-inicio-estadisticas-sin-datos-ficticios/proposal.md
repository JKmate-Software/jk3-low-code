## Why

En la pantalla de inicio del CRM (`abm/crm_inicio`, proceso `112335116-crm_inicio`), el panel de
indicadores del vendedor muestra números inventados: "4" en todos los valores cuando está en "Mes
actual", "14" cuando está en el año, y la calificación "ORO" en los dos casos. Esos valores no se
calculan: están fijos en el stored procedure `PROC_GET_ESTADISTICAS_CRM`, que no consulta ninguna
tabla y ni siquiera usa el parámetro `COD_USUARIO`. Cualquier vendedor que abre el CRM ve números
que parecen reales y no lo son.

## What Changes

- `PROC_GET_ESTADISTICAS_CRM` deja de devolver valores fijos: todos los indicadores
  (`COTIZACIONES_X_CERRAR`, `VALOR_COMISION`, `CALIFICACION`, `VALOR_VENTA`,
  `PORCENTAJE_PRESUPUESTO`, `RANKING`, `MORA`, `DIAS_SIN_ACTIVIDAD`) pasan a `NULL`, tanto en la
  rama `TIPO = 'MES'` como en `TIPO = 'ANIO'`. `FECHA_ACTUAL` sigue calculándose como hoy. La firma
  del SP (parámetros y columnas de salida) y la estructura `IF MES / ANIO` no cambian.
- La función `cargarEstadisticas` (evento `FORM_SCRIPTS`) muestra "—" en cada label cuando el
  indicador viene sin dato. Los adornos de formato (`$`, `%`, `#`) se aplican solo cuando hay un
  valor real, para que nunca aparezca `null%`, `$null` ni `#null`.
- Dos bloques del panel directamente se ocultan cuando su indicador viene sin dato, y vuelven a
  mostrarse si llega un valor:
  - "Cotizaciones por cerrar": se ocultan el número y el rótulo; la flecha a
    `/abm/crm_cotizaciones` sigue visible.
  - "<n> días sin actividad".

  "Ventas potenciales" no se oculta: sin dato muestra "Ventas potenciales: —". Los demás
  indicadores (calificación, ventas, presupuesto, ranking y mora) también siguen mostrando "—".
- En el HTML del control HTMLBOX `CONTROL_FORM_1117411295` se quita el texto fijo
  "Ventas potenciales: $4" del span `lblValorComisiones`. Así no se ve un dato falso mientras el
  webservice no respondió o si la llamada falla.
- No se agrega ningún cálculo real de indicadores (queda fuera de alcance). El día que el SP
  calcule valores, la pantalla ya los va a mostrar formateados sin volver a tocar el JS.

## Capabilities

### New Capabilities
- `crm_inicio/indicadores-gestion-vendedor`: comportamiento del panel de indicadores del vendedor
  en el inicio del CRM (cotizaciones por cerrar, ventas potenciales, calificación, ventas,
  presupuesto, ranking, mora, días sin actividad) para "Mes actual" y año, incluido el estado sin
  datos.

### Modified Capabilities
(ninguna: no existe spec previa de `crm_inicio` en `openspec/specs/`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/112335116-crm_inicio/` (`abm/crm_inicio`)
  - Evento `eventos/112335116-FORM_SCRIPTS.js`, función `cargarEstadisticas` (es un evento que ya
    existe, así que se edita el `.js`).
  - Control HTMLBOX `CONTROL_FORM_1117411295` (`COD_PROCESO_SISTEMA_CONTROL 1117411295`): solo se
    toca la propiedad `TEXTO`, en el literal "Ventas potenciales: $4".
- **Tools MCP**: `modificar_control` (propiedad `TEXTO` del HTMLBOX) y `compilar_y_previsualizar`.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_ESTADISTICAS_CRM`, sin cambio de esquema
  ni de firma, solo cambia la lógica interna. El script va en
  `db-scripts/crm_inicio/pendientes/`.
- **Consumidores del SP** (según `JKMT_DONDE_SE_USA`):
  - Webservice `PROC_GET_ESTADISTICAS_CRM` → `abm/crm_inicio`, `FORM_SCRIPTS` (**riesgo MEDIO**:
    cambia la lógica interna con la misma firma). Es el único consumidor y es justamente el
    formulario que se adapta en este change.
- **Dependencias nuevas en `dependencias.json`**: ninguna. El webservice `PROC_GET_ESTADISTICAS_CRM`
  ya está linkeado.
