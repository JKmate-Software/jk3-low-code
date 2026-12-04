## Why

En `abm/facturacion_comprobantes_rend` (solapas Créditos y Cuotas Periódicas) hoy el combo
"Usuario Imputa" decide a nombre de quién sale la factura en Créditos, en vez de servir solo como
filtro. Los checks "Usar Tipo Comprobante y Talonario seleccionado" no hacen nada, la fecha arranca
vacía, Registrar no muestra el spinner y, al terminar, deja la grilla cargada con datos ya
procesados. El desarrollador pidió ordenar ese comportamiento para que el circuito de facturación de
comprobantes rendidos sea predecible.

## What Changes

- **Usuario Imputa** (`ddlUsuCre`, `ddlUsuCuo`): pasa a ser solo un filtro de búsqueda. Registrar
  manda siempre `_cod_usuario` (el usuario logueado) como `COD_USUARIO`. En Créditos se quita la
  validación "Debe seleccionar Usuario Imputa." y deja de enviarse `ddlUsuCre` a
  `Get_Fac_Comp_Rend_Cred`. **BREAKING**: la factura de Créditos deja de quedar a nombre del usuario
  elegido en el combo.
- **Checks `IN_CHECK` (Créditos) e `IN_CHECK_CUO_PER` (Cuotas)**: con el check tildado se ven el
  tipo de comprobante y el talonario de esa solapa (`ddlTipComCre`/`ddlTalCre`,
  `ddlTipComCuo`/`ddlTalCuo`); con el check destildado se ocultan. Se aplica al cambiar el check y al
  cargar el formulario.
- **Registrar** (ambas solapas): exige el check tildado y los dos combos elegidos; muestra
  `#spinner` durante todo el proceso; al terminar sin errores muestra un mensaje de éxito y limpia la
  grilla y el filtro (`FILTRO_CREDITO` / `FILTRO_CUOTA`). Si alguna fila no se facturó, la grilla
  queda con el resultado de cada fila.
- **Buscar en Cuotas** (`buscarCuota`): ni el tipo de comprobante ni el talonario son obligatorios, y
  tampoco el check. El talonario se envía en `PCOD_TALONARIO` solo si `IN_CHECK_CUO_PER` está tildado
  y tiene valor; si no, va vacío. Este change **no** modifica `REND_CUOTAS_PERIODICAS_JK3`: lo actualiza
  otra persona para que devuelva datos con `PCOD_TALONARIO` nulo. Hasta que eso esté, buscar sin
  talonario no trae filas.
- **Fechas**: `txtFecCre` y `txtFecCuo` arrancan con la fecha del día.
- **Correcciones del JS existente**:
  - `return fasle;` → `return false;` en el Registrar de Cuotas.
  - El Registrar de Créditos deja de indexar `resultadosGrid[0]` sin validar:
    `PROC_FAC_COMP_REND_CRED` no hace `SUSPEND` y el webservice devuelve 0 filas.
  - La `FECHA` que se manda a `Get_Fac_Comp_Rend_Cred` pasa a `YYYY-MM-DD` (EVT-03).

## Capabilities

### New Capabilities
- `facturacion_comprobantes_rend/registro-comprobantes-rendidos`: búsqueda y facturación (Registrar)
  de cuotas de créditos y cuotas periódicas rendidas: filtros, combos de tipo de comprobante y
  talonario, usuario de la factura y comportamiento de la pantalla al registrar.

### Modified Capabilities
_Ninguna._ No hay spec previa de este formulario.

## Impact

- **Formulario**: `JK3-ADA/Forms/100385157-facturacion_comprobantes_rend` (`abm/facturacion_comprobantes_rend`).
  - Eventos existentes que se editan:
    - `eventos/100385157-FORM_ONLOAD.js`
    - `eventos/100385157-FORM_SCRIPTS.js`
    - `eventos/100385157-100383290-CONTROL_FORM_100383290_CLICK.js` (Registrar Créditos)
    - `eventos/100385157-100383292-CONTROL_FORM_100383292_CLICK.js` (Registrar Cuotas)
  - Eventos nuevos: `change` de `IN_CHECK` (111251153) y de `IN_CHECK_CUO_PER` (111251156).
- **Tools MCP**: `crear_evento_control` (los dos `change`) y `compilar_y_previsualizar`. No se crean,
  modifican ni mueven controles.
- **BD**: sin cambios de esquema. No se modifican procedures ni webservices; en particular
  `REND_CUOTAS_PERIODICAS_JK3`, `PROC_FAC_COMP_REND_CRED` y `PROC_FAC_COMP_REND_CUO_PER` quedan como
  están.
- **Dependencias**: ninguna nueva. Se siguen usando los mismos webservices ya linkeados.
- **Usuarios**: en Créditos la factura pasa a quedar a nombre del usuario logueado. Hay que avisarlo a
  quien hoy usa el combo para "facturar a nombre de otro".
