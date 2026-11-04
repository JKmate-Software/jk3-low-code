# cierre_comprobantes_proveedores/seleccion-multiple-cierre-comprobantes Specification

## Purpose

Define cómo se seleccionan varios comprobantes en `GRILLA_LISTADO_COMPROBANTES_PROV` del formulario
Cierre de comprobantes de Proveedores (100841196), cómo se cierran en lote con "Cerrar comprobante"
y cómo responde "Ver detalle" según la cantidad de filas seleccionadas.

## Requirements

### Requirement: Selección múltiple en la grilla de comprobantes
`GRILLA_LISTADO_COMPROBANTES_PROV` SHALL permitir tildar varias filas a la vez. Cada fila SHALL
identificarse por `COD_COMPROBANTE_PROVEEDOR`, una columna oculta marcada como clave primaria.

#### Scenario: Tildar varias filas
- **WHEN** la grilla tiene resultados y el usuario tilda tres filas
- **THEN** `FuncionesGrillas.seleccionado("GRILLA_LISTADO_COMPROBANTES_PROV")` devuelve los tres `COD_COMPROBANTE_PROVEEDOR`

### Requirement: Cierre en lote de los comprobantes seleccionados
Al presionar "Cerrar comprobante" (`CONTROL_FORM_100842789`) con al menos una fila tildada, el
sistema SHALL pedir confirmación con `BSConfirm` indicando la cantidad de comprobantes. Si el
usuario acepta, SHALL cerrarlos todos en una sola operación.

#### Scenario: Cierre confirmado
- **WHEN** hay 5 filas tildadas, el usuario presiona "Cerrar comprobante" y acepta el `BSConfirm`
- **THEN** se invoca `PROC_LLENAR_TABLA_TEMP_FILTRO` con las 5 claves y luego `PROC_CERRAR_COMP_PROV_FILTRO` con el `FILTRO` devuelto y `_cod_usuario`, en una sola llamada por webservice

#### Scenario: Cierre cancelado
- **WHEN** el usuario cancela el `BSConfirm`
- **THEN** no se invoca ningún webservice y la selección queda como estaba

### Requirement: Cierre sin filas seleccionadas
Si no hay filas tildadas al presionar "Cerrar comprobante", el sistema SHALL avisar con `BSAlert`
que debe seleccionar al menos un comprobante. No SHALL invocar ningún webservice.

#### Scenario: Sin selección
- **WHEN** el usuario presiona "Cerrar comprobante" sin filas tildadas
- **THEN** se muestra "Debe seleccionar al menos un comprobante para cerrar" y no se cierra nada

### Requirement: Tope de comprobantes por cierre
Si hay más de 4000 filas tildadas, el sistema MUST no ejecutar el cierre. SHALL avisar con
`BSAlert` el máximo permitido y la cantidad seleccionada.

#### Scenario: Selección mayor al tope
- **WHEN** hay 4001 filas tildadas y el usuario presiona "Cerrar comprobante"
- **THEN** se muestra un `BSAlert` indicando el máximo de 4000 y no se invoca ningún webservice

### Requirement: Revalidación al cerrar
`PROC_CERRAR_COMP_PROV_FILTRO` SHALL cerrar solo los comprobantes que sigan con
`ESTADO_COMPROBANTE = 'Abierto'`, `ANULADO = 0` y al menos un renglón con `CANTIDAD_PENDIENTE > 0`.
Los demás SHALL omitirse y contarse en `CANT_OMITIDOS`.

#### Scenario: Un comprobante ya fue cerrado por otro usuario
- **WHEN** de 3 comprobantes seleccionados uno ya tiene `ESTADO_COMPROBANTE = 'Cerrado'`
- **THEN** el SP devuelve `RESULTADO = 1`, `CANT_CERRADOS = 2` y `CANT_OMITIDOS = 1`, y el formulario informa ambas cantidades con `BSAlert`

### Requirement: Efecto del cierre sobre cada comprobante
Por cada comprobante cerrado, el sistema SHALL marcar `COMPROBANTES_PROVEEDORES` con
`ESTADO_COMPROBANTE = 'Cerrado'`, `COD_USUARIO_CERRO` y `FECHA_HORA_CERRO`. En cada renglón de
`DET_COMPROBANTES_PROVEEDORES` con `CANTIDAD_PENDIENTE > 0`, SHALL fijar `CANTIDAD_CERRO` en ese
pendiente y sumarlo a `CANTIDAD_RECHAZADO`, igual que `PROC_CERRAR_COMPROBANTE_PROV`.

#### Scenario: Renglones con pendiente
- **WHEN** se cierra un comprobante con dos renglones, uno con `CANTIDAD_PENDIENTE = 3` y otro con 0
- **THEN** el primero queda con `CANTIDAD_CERRO = 3` y `CANTIDAD_RECHAZADO` incrementado en 3, y el segundo no se modifica

### Requirement: Resultado del cierre visible y reconsulta
Tras el cierre, el sistema SHALL informar con `BSAlert` la cantidad cerrada (y la omitida si hay),
ocultar `GRILLA_INFERIOR` y volver a ejecutar la consulta con los filtros vigentes.

#### Scenario: Cierre exitoso
- **WHEN** `PROC_CERRAR_COMP_PROV_FILTRO` devuelve `RESULTADO = 1` y `CANT_CERRADOS = 5`
- **THEN** se informa "Se cerraron 5 comprobantes" y la grilla se recarga sin esos comprobantes

#### Scenario: Error de contrato o de invocación
- **WHEN** `PROC_LLENAR_TABLA_TEMP_FILTRO` o `PROC_CERRAR_COMP_PROV_FILTRO` fallan, o el segundo devuelve `RESULTADO = 0`
- **THEN** se muestra con `BSAlert` el `MENSAJE_ERROR` o el detalle del error y la grilla no se recarga

### Requirement: Limpieza de la tabla temporal
`PROC_CERRAR_COMP_PROV_FILTRO` SHALL borrar de `TABLA_TEMPORAL_FILTRO` todas las filas del
`FILTRO` recibido, tanto si cierra comprobantes como si devuelve `RESULTADO = 0` por validación.

#### Scenario: Después del cierre
- **WHEN** termina `PROC_CERRAR_COMP_PROV_FILTRO` con un `FILTRO` dado
- **THEN** `SELECT COUNT(*) FROM TABLA_TEMPORAL_FILTRO WHERE FILTRO = <ese filtro>` devuelve 0

### Requirement: Ver detalle según la cantidad seleccionada
"Ver detalle" (`btnVerDetalle`) SHALL mostrar el detalle en `GRILLA_INFERIOR` solo con exactamente
una fila tildada. Sin filas, o con más de una, SHALL avisar con `BSAlert` el motivo y no invocar
`getDetalleCompProveedor`.

#### Scenario: Una fila seleccionada
- **WHEN** hay una sola fila tildada y el usuario presiona `btnVerDetalle`
- **THEN** se invoca `getDetalleCompProveedor` con su `COD_COMPROBANTE_PROVEEDOR` y se muestra `GRILLA_INFERIOR`

#### Scenario: Varias filas seleccionadas
- **WHEN** hay 3 filas tildadas y el usuario presiona `btnVerDetalle`
- **THEN** se muestra "Seleccionó 3 comprobantes; para ver el detalle seleccione solo uno" y no se carga `GRILLA_INFERIOR`

#### Scenario: Ninguna fila seleccionada
- **WHEN** no hay filas tildadas y el usuario presiona `btnVerDetalle`
- **THEN** se muestra "Debe seleccionar una fila para ver el detalle del comprobante" y no se invoca ningún webservice
