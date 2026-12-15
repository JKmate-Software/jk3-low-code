## ADDED Requirements

### Requirement: Neto de la orden generada según la cantidad
`PROC_GENE_ORDENES_SERV_SEP_JK3` SHALL grabar en cada renglón de `DET_COMPROBANTES_PROVEEDORES`
`IMPORTE = SERVICIO_SEPELIO_ARTICULOS.PRECIO_COSTO` (precio unitario) y
`NETO = PRECIO_COSTO × CANTIDAD` redondeado a 2 decimales, y en `COMPROBANTES_PROVEEDORES.NETO` SHALL
grabar la suma de los `NETO` de los renglones de esa orden. El campo de salida `TOTAL` SHALL devolver ese
mismo neto de cabecera.

#### Scenario: Renglón con cantidad mayor a 1
- **WHEN** se genera la orden de un proveedor con un único artículo de `CANTIDAD = 5` y `PRECIO_COSTO = 248000`
- **THEN** el renglón queda con `IMPORTE = 248000` y `NETO = 1240000`, y `COMPROBANTES_PROVEEDORES.NETO = 1240000`

#### Scenario: Varios renglones
- **WHEN** la orden de un proveedor tiene un artículo de 2 × 1000 y otro de 1 × 500
- **THEN** los renglones quedan con `NETO` 2000 y 500, y la cabecera con `NETO = 2500`

#### Scenario: Cantidad 1 no cambia
- **WHEN** todos los artículos de la orden tienen `CANTIDAD = 1`
- **THEN** los netos de renglón y cabecera son iguales a los que se grababan antes del cambio

### Requirement: Validación previa con contrato RESULTADO/MENSAJE_ERROR
`PROC_GENE_ORDENES_SERV_SEP_JK3` SHALL devolver, además de sus campos actuales, `RESULTADO` (1 éxito /
0 error) y `MENSAJE_ERROR`. Antes de grabar cualquier dato SHALL validar, en este orden:
1. que el servicio tenga renglones en `SERVICIO_SEPELIO_ARTICULOS` sin `COD_COMPROBANTE_PROVEEDOR` y con
   proveedor asignado;
2. que `COD_TALONARIO_NUEVO` exista en `TALONARIOS`;
3. que el modelo `COD_CIRCUITO_MODELO` tenga `COD_PROCESO_INICIAL`;
4. que ninguno de esos renglones tenga `PRECIO_COSTO` o `CANTIDAD` nulos.

Ante el primer fallo SHALL devolver una única fila con `RESULTADO = 0` y un `MENSAJE_ERROR` legible para
el usuario, sin insertar ni actualizar nada. En el caso exitoso SHALL devolver una fila por orden generada,
como hoy, con `RESULTADO = 1` y `MENSAJE_ERROR` nulo.

#### Scenario: Sin renglones pendientes
- **WHEN** se llama al SP para un servicio cuyos artículos ya tienen orden o no tienen proveedor
- **THEN** devuelve una fila con `RESULTADO = 0` y un mensaje de que no hay artículos con proveedor pendientes de orden, y no se crea ningún `COMPROBANTES_PROVEEDORES`

#### Scenario: Talonario inexistente
- **WHEN** `COD_TALONARIO_NUEVO` no existe en `TALONARIOS`
- **THEN** devuelve `RESULTADO = 0` con un mensaje de talonario inexistente y no se graba nada

#### Scenario: Circuito sin proceso inicial
- **WHEN** `CIRCUITOS_MODELOS.COD_PROCESO_INICIAL` del modelo elegido es nulo o el modelo no existe
- **THEN** devuelve `RESULTADO = 0` con un mensaje de circuito sin proceso inicial y no se graba nada

#### Scenario: Renglón sin precio
- **WHEN** uno de los renglones pendientes con proveedor tiene `PRECIO_COSTO` nulo
- **THEN** devuelve `RESULTADO = 0` con un mensaje que identifica el artículo y no se genera ninguna orden, tampoco las de otros proveedores

#### Scenario: Generación exitosa
- **WHEN** las validaciones pasan y hay dos proveedores pendientes
- **THEN** devuelve dos filas, cada una con su `NRO_COMPROBANTE`, `RESULTADO = 1` y `MENSAJE_ERROR` nulo

### Requirement: Guardar informa el motivo cuando no se generan órdenes
En `CONTROL_FORM_100381505_CLICK`, si la respuesta de `Insertar_Orden_Serv_Sep` trae una fila con
`RESULTADO = 0`, el formulario SHALL mostrar `MENSAJE_ERROR` con `BSAlert` en lugar de la lista de
comprobantes, y SHALL recargar la grilla igual (los convenios ya se grabaron con
`Actualizar_Convenio_Art_sep`).

#### Scenario: Error de validación
- **WHEN** se presiona Guardar Cambios y el SP devuelve `RESULTADO = 0` por un renglón sin precio
- **THEN** se muestra el mensaje del SP, no aparece "Se generó el nro de comprobante" y la grilla se recarga

#### Scenario: Éxito
- **WHEN** el SP devuelve filas con `RESULTADO = 1`
- **THEN** el aviso lista los `NRO_COMPROBANTE` igual que hoy
