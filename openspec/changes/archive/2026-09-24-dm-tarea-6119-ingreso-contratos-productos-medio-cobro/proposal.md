**Tarea JKmate:** #6119

## Why

En `abm/ingreso_contratos`, sección Artículos, el botón "Agregar producto" (`BTN_ASIGNAR`) falla con
"Input string was not in a correct format" cuando `CANTIDAD_CONTRATOS` está vacío (se envía `""` a un
parámetro `INTEGER` de `PROC_INS_CONTRATOS_ARTICULOS_IV`), y si se presiona varias veces seguidas
inserta el mismo producto tantas veces como clicks, duplicando registros en
`PRE_CONTRATOS_ARTICULOS`. "Agregar artículo" (`ARTICULOS_ADICIONALES`) arrastra el mismo defecto de
conversión.

## What Changes

- `BTN_ASIGNAR_CLICK`: validar antes de invocar `PROC_INS_CONTRATOS_ARTICULOS_IV` que
  `CANTIDAD_CONTRATOS` no esté vacío y sea un entero mayor a 0; si no, `BSAlert()` y no se llama al SP.
  El valor se envía convertido a entero.
- `ARTICULOS_ADICIONALES_CLICK`: misma validación de `CANTIDAD_CONTRATOS`, más control de que haya
  al menos un producto en `GRILLA_DESCUENTOS_2` (hoy `ultRegistro` queda `undefined`) y de que
  `LISTA_PRECIOS_ADICIONAL` esté seleccionada, antes de abrir el browser / invocar
  `PROC_INS_ARTICULOS_ADICIONAL_IV`.
- Protección anti doble click en ambos botones: el botón se deshabilita al hacer click y se
  rehabilita recién cuando termina toda la cadena de llamadas (insert → `PROC_GET_CONTRATOS_ARTICULOS_IV`
  → `PROC_GET_TOTALES_IV`), tanto en éxito como en error.
- `BTN_GUARDAR_CONTRATO_VAL` ("Guardar contrato validado"): si al hacer click no hay medio de cobro
  registrado (`COD_MEDIO_COBRO` vacío) **ni** modalidad cargada en el frame de medios de cobro
  (`FRAME_MODCOBRO_MODALIDAD` vacío), no se invoca `guardarContrato()`: se muestra un `BSAlert()` y el
  ABM conserva todos los datos cargados (sin recargar ni limpiar). Si hay modalidad elegida, se
  mantiene el flujo actual (el frame registra/valida el medio de cobro y luego guarda).
  `BTN_GUARDAR_CONTRATO_PRE` ("Guardar contrato pre ingresado") no cambia.
- **Fuera de alcance por ahora**: impedir productos repetidos a nivel de negocio (validación en SP);
  validación de medio de cobro del lado de `PROC_GUARDAR_CONTRATO_IV`.

### Pendiente de confirmación (NO se implementa en este change hasta que se defina)

- **"Dos botones con el mismo nombre"**: en la instancia DESARROLLO solo existe un "Agregar producto"
  (`BTN_ASIGNAR`). Hipótesis: los dos síntomas reportados (duplicación / error "Input string") son el
  mismo botón según `CANTIDAD_CONTRATOS` esté cargado o vacío. El desarrollador lo confirma.

## Capabilities

### New Capabilities
- `ingreso_contratos/carga-productos-contrato`: validación de cantidad y protección anti doble click
  al agregar productos y artículos adicionales al pre-contrato, y medio de cobro obligatorio al
  guardar el contrato validado.

### Modified Capabilities
- (ninguna)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/100841368-ingreso_contratos/`
  - `eventos/100841368-100846016-BTN_ASIGNAR_CLICK.js`
  - `eventos/100841368-100846030-ARTICULOS_ADICIONALES_CLICK.js`
  - `eventos/100841368-100845962-BTN_GUARDAR_CONTRATO_VAL_CLICK.js`
- **Tools MCP para cambio estructural**: ninguna (solo edición de eventos existentes) + `compilar_y_previsualizar` al final.
- **Cambios de BD**: sin cambios de esquema; SPs `PROC_INS_CONTRATOS_ARTICULOS_IV`,
  `PROC_INS_ARTICULOS_ADICIONAL_IV`, `PROC_GET_CONTRATOS_ARTICULOS_IV`, `PROC_GET_TOTALES_IV` y
  `PROC_GUARDAR_CONTRATO_IV` se usan sin modificar.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Referencia a futuro (medio de cobro en SP)**: `JKMT_DONDE_SE_USA('PROC_GUARDAR_CONTRATO_IV')`
  devuelve un único consumidor (`abm/ingreso_contratos`, `FORM_SCRIPTS`) → riesgo bajo si luego se
  decide validar también en el SP.
