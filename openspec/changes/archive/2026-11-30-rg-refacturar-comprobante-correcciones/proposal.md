## Why

El formulario `abm/refacturar_comprobante` (111741640) quedó a medio terminar. Una revisión de código
encontró 18 defectos. Algunos hacen que la operación no funcione: el guardado de datos del cliente y
la refacturación salen en paralelo, varios parámetros van siempre vacíos y el resultado se lee del
webservice equivocado. Otros la vuelven peligrosa, porque permiten refacturar dos veces sin
confirmación una operación irreversible. Además, los objetos de BD que usa se crearon a mano en
DESARROLLO (SQLHammer, 17 al 26/11/2026), sin change ni migración, y no existen en TEPIC.

Al verificar contra DESARROLLO aparecieron tres defectos más:

- `PROC_REFACTURAR_COMP` nunca asigna `RESULTADO = 1`, así que el formulario toma cada refacturación
  exitosa como error.
- El formulario no envía `PCOD_USUARIO`.
- El VFS en disco (`JK3-ADA/Forms/111741640-refacturar_comprobante/eventos/`) está desactualizado
  respecto de la BD: las versiones vigentes de `BTNREFACTURAR_CLICK`,
  `GRILLA_COMPROBANTES_SELECCIONFILA` y `FORM_SCRIPTS` están solo en la BD.

## What Changes

- **Secuencia de refacturación**: `PROC_REFACTURAR_COMP` se llama solo desde el callback de éxito de
  `PROC_UPD_SEMI_FIL_DATCOMP`. Antes se pide confirmación con `BSConfirm` y, al terminar bien, se
  recarga la grilla y se limpia la selección. Así no se puede refacturar dos veces el mismo
  comprobante.
- **Parámetros correctos**:
  - `#chkMantenerAsientoContable` (le faltaba el `#`).
  - `CODIGO_POSTAL` desde `#CODIGO_POSTAL`.
  - `USO_CFDI33` / `REGIMEN_FISCAL_MEX` leídos con `JKSelectInstances`.
  - `PCOD_USUARIO = _cod_usuario`.
  - Se deja de enviar `PFECHA_COMP`, que el SP no declara.
- **Fecha de la nueva factura**: `#fecha_refacturar` pasa a ser la fecha de la nueva factura (se
  envía como `PFECHA_NUEVA`). Arranca en hoy, es editable y ya no se pisa al seleccionar una fila. Su
  título se aclara.
- **Validaciones**:
  - Hace falta una fila seleccionada, un motivo de cancelación y los datos del cliente cargados
    (`#FILTRO`).
  - En la selección de fila se evalúa `datosClientes[0].RESULTADO`, no `resultados[0].RESULTADO`.
  - Si `datosClientes` viene vacío, se avisa en vez de romper `getDatosClientes`.
  - `#FILTRO` y los datos del cliente se limpian antes de cada selección y al deseleccionar.
- **Mensajes y UX**:
  - `alert()` se reemplaza por `BSAlert` en todos los eventos.
  - El callback de error de `BTNFILTRAR_CLICK` avisa al usuario.
  - Se usa `#spinner` (no `#spinner2`), con `show`/`hide` en Filtrar, en la selección de fila y en
    Refacturar.
- **Limpieza y robustez**:
  - Se elimina el código sobrante de la selección de fila (`let filtro`, la mezcla de `fila` y
    `data`).
  - La fila seleccionada se toma de una única fuente.
  - El botón "ver comprobante" de la grilla ya no interpola `NRO_COMPROBANTE` sin escapar en un
    `onclick`.
  - La grilla se inicializa vacía en `FORM_ONLOAD`.
- **SP**: `PROC_REFACTURAR_COMP` devuelve `RESULTADO = 1` cuando refactura y mantiene `0` con
  `MENSAJE` en los rechazos. La firma no cambia.
- **Dependencias**: se declara el browser `PROC_GET_CLIENTES_FILTRO`, que se usa pero no está
  linkeado. Los webservices `verComprobante`, `PROC_GENERAR_FILTRO`, `PROC_REFACTURAR_COMP` y
  `PROC_GET_FORMATO_COMPROBANTE` ya están declarados en DESARROLLO.
- **Sin cambio (verificado)**: `verComprobante` lee `MENSAJE_ERROR` porque
  `PROC_GET_FORMATO_COMPROBANTE` devuelve ese campo. `PROC_INS_SEMI_FIL_DATCOMP`,
  `PROC_UPD_SEMI_FIL_DATCOMP` y `PROC_REFACTURAR_COMP` devuelven `MENSAJE`.
- **Llevar a TEPIC**: este change adopta los objetos de BD que se crearon a mano en DESARROLLO, para
  subirlos como migración al archivar.

## Capabilities

### New Capabilities
- `refacturar_comprobante/refacturacion-comprobante`: refacturación de un comprobante timbrado desde el formulario
  `abm/refacturar_comprobante`. Cubre la selección, la edición de los datos del receptor, la
  confirmación, la secuencia de webservices, la fecha de la nueva factura, los mensajes y la recarga
  posterior.

### Modified Capabilities
<!-- ninguna: no existe spec previo del formulario -->

## Impact

- **Formulario**: `JK3-ADA/Forms/111741640-refacturar_comprobante/`. Eventos que se reescriben
  completos, partiendo de la versión vigente en la BD y no de la del disco:
  - `GRILLA_COMPROBANTES_SELECCIONFILA` (control 1117411279)
  - `BTNREFACTURAR_CLICK` (1117411284)
  - `BTNFILTRAR_CLICK` (1117411276)
  - `SEARCH_CLIENTE_CLICKBUSCAR` (1117411274)
  - `FORM_SCRIPTS`
  - `FORM_ONLOAD`
- **Tools MCP**:
  - `crear_evento_control` / `crear_evento_formulario`: nueva versión con el código completo.
  - `modificar_control`: título de `fecha_refacturar` (1117411283).
  - `linkear_browser_formulario`: browser `PROC_GET_CLIENTES_FILTRO`, con confirmación previa.
  - `compilar_y_previsualizar`.
- **BD**:
  - `CREATE OR ALTER PROCEDURE PROC_REFACTURAR_COMP`, misma firma: script en
    `db-scripts/refacturar_comprobante/pendientes/proc-refacturar-comp-resultado.sql`, con respaldo
    en `rollback/`.
  - Se adoptan en el archive, para migrarlos a TEPIC, los objetos ya creados en DESARROLLO:
    - tabla `SEMI_FILTRO_DATOS_COMPROBANTE` y su PK;
    - `PROC_INS_SEMI_FIL_DATCOMP`;
    - `PROC_UPD_SEMI_FIL_DATCOMP`;
    - `PROC_REFACTURAR_COMP` de 7 parámetros (filas de `DB_AUDITORIA_CAMBIOS` 1378-1382, 1494, 1495,
      1500, 1501, 1517 y 1518, y la del script nuevo).
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `PROC_REFACTURAR_COMP` → `abm/refacturar_comprobante`, `BTNREFACTURAR_CLICK` (riesgo **MEDIO**:
    cambia solo la lógica interna, con la misma firma). Es el único consumidor.
- **Dependencias nuevas a declarar** en `dependencias.json`: browser `PROC_GET_CLIENTES_FILTRO`.
- **Fuera de alcance**:
  - Renombrar el browser al formato `BROW_`.
  - Reescribir la lógica contable o de facturas hijas de `PROC_REFACTURAR_COMP`.
  - Timbrar la nueva factura.
