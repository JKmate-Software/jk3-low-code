# traslado-anticipo-proveedor Specification

## Purpose

Define cómo el formulario `abm/traslado_anticipo_proveedores` genera el traslado de anticipos de
proveedor, para que cada aplicación de un anticipo se traslade una sola vez, por su importe, y quede
vinculada al traslado que la incluyó.

## Requirements

### Requirement: Solo se marcan las aplicaciones trasladadas
`PROC_GEN_TRASL_ANT_PROV_JK3` MUST asignar `CUOTAS_PROVEEDORES.COD_MOVIMIENTO_TRAS_ANT` únicamente a las aplicaciones de las filas seleccionadas de `SEMI_PAGOS_ANTIC_TRASL_PROV` que entraron en el traslado: mismo anticipo (`COD_MOVIMIENTO_FONDO`), crédito de la factura de la fila, `FECHA_PAGO` igual a `FECHA_APLICACION` y sin traslado previo.

#### Scenario: Se procesa una de dos facturas del mismo anticipo
- **WHEN** el anticipo tiene aplicaciones libres a las facturas A y B, y en `GRILLA_TRASLADO` solo se selecciona la fila de A antes de `BTN_PROCESAR`
- **THEN** se genera un traslado por el importe de A, solo las cuotas de A quedan con `COD_MOVIMIENTO_TRAS_ANT` de ese traslado, y la fila de B vuelve a aparecer al consultar la grilla

#### Scenario: Aplicación anterior del mismo anticipo ya trasladada
- **WHEN** el anticipo tiene una aplicación de junio ya trasladada y se procesa una aplicación nueva de octubre
- **THEN** la cuota de junio conserva su `COD_MOVIMIENTO_TRAS_ANT` original

### Requirement: Un traslado por anticipo y fecha con el total seleccionado
`PROC_GEN_TRASL_ANT_PROV_JK3` MUST generar un único movimiento de traslado por anticipo, proveedor, cuenta y fecha de traslado, cuyo `TOTAL` sea la suma de los importes pendientes de las filas seleccionadas de ese grupo.

#### Scenario: Dos aplicaciones del mismo anticipo el mismo día
- **WHEN** se seleccionan las filas de las facturas 17045612 ($3.011,93) y 19831101 ($2.746,07) del anticipo X-0000-00000592, ambas con fecha de aplicación 30/11/2026, con "Usar la fecha de aplicación" tildado
- **THEN** se genera un solo traslado por $5.758 y las dos cuotas quedan vinculadas a él

### Requirement: No se trasladan aplicaciones ya trasladadas
`PROC_GEN_TRASL_ANT_PROV_JK3` MUST recalcular, al procesar, el importe de cada fila seleccionada contra las aplicaciones que siguen sin traslado, y MUST excluir las filas sin importe pendiente.

#### Scenario: Doble clic en Procesar
- **WHEN** se procesa con éxito y se vuelve a ejecutar `PROC_GEN_TRASL_ANT_PROV_JK3` con el mismo `FILTRO`
- **THEN** no se genera ningún traslado nuevo y el SP devuelve `RESULTADO = 0` con `MENSAJE_ERROR` indicando que no hay aplicaciones pendientes en la selección

#### Scenario: Otra sesión trasladó parte de la selección
- **WHEN** entre la consulta de la grilla y `BTN_PROCESAR` otro usuario trasladó la aplicación de una de las filas seleccionadas
- **THEN** esa fila no suma al traslado y las demás se trasladan normalmente

### Requirement: Selección vacía
`PROC_GEN_TRASL_ANT_PROV_JK3` MUST devolver `RESULTADO = 0` con un `MENSAJE_ERROR` y sin generar movimientos cuando el `FILTRO` no tiene filas seleccionadas.

#### Scenario: Procesar sin seleccionar filas
- **WHEN** se presiona `BTN_PROCESAR` sin filas seleccionadas en `GRILLA_TRASLADO`
- **THEN** no se generan traslados y el formulario muestra el `MENSAJE_ERROR` con `BSAlert`

### Requirement: La grilla se actualiza después de procesar
El evento click de `BTN_PROCESAR` MUST, ante `RESULTADO = 1`, volver a consultar `GRILLA_TRASLADO` con `actualizar_Traslado_Anticipo_Proveedores` (nuevo `FILTRO`), y ante `RESULTADO != 1` o error del webservice MUST mostrar el mensaje con `BSAlert`.

#### Scenario: Proceso exitoso
- **WHEN** `PROC_GEN_TRASL_ANT_PROV_JK3` devuelve `RESULTADO = 1`
- **THEN** se muestra "Se generaron los comprobantes de traslados", la grilla se recarga y ya no muestra las filas trasladadas

#### Scenario: No quedan filas pendientes
- **WHEN** la recarga de `llenarGrilla()` no devuelve filas
- **THEN** `GRILLA_TRASLADO` queda vacía y `varForm.filtro` vuelve a 0
