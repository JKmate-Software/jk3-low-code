# validacion-grabacion Specification

## Purpose

Evita que `recepcion_mercaderia` (1002011643) intente grabar filas sin los datos que la grabación
necesita y que informe éxito cuando la grabación falló.

## Requirements

### Requirement: Depósito y centro de costo obligatorios con PRJ_FUTURO

Con el precompilador `PRJ_FUTURO` activo, al presionar el botón de grabar, cada fila seleccionada
de la grilla `ORDENES_COMPRAS` SHALL tener cargados el depósito (`COD_DEPOSITO_INGRESO`) y el
centro de costo (`COD_CENTRO_COSTO_DET`). Si a alguna le falta uno de los dos, el formulario SHALL
avisar indicando la fila y el dato faltante, y no llamar a ningún webservice de grabación. Sin
`PRJ_FUTURO` la validación queda como hoy.

#### Scenario: Fila seleccionada sin depósito

- **WHEN** con `PRJ_FUTURO` el operador selecciona una fila sin depósito y presiona grabar
- **THEN** ve un mensaje que indica que falta el depósito en esa fila, y no se graba nada

#### Scenario: Fila seleccionada sin centro de costo

- **WHEN** con `PRJ_FUTURO` el operador selecciona una fila con depósito pero sin centro de costo
  y presiona grabar
- **THEN** ve un mensaje que indica que falta el centro de costo en esa fila, y no se graba nada

#### Scenario: Fila no seleccionada sin datos

- **WHEN** una fila no seleccionada no tiene depósito ni centro de costo y las seleccionadas sí
- **THEN** la recepción se graba normalmente

### Requirement: Cantidades e importe de las filas seleccionadas con PRJ_FUTURO

Con `PRJ_FUTURO`, cada fila seleccionada SHALL tener cantidad recibida o cantidad a rechazar mayor a
0; si tiene cantidad recibida mayor a 0, su total con IVA SHALL ser mayor a 0; y al menos una fila
seleccionada SHALL tener cantidad recibida mayor a 0. Si no, el formulario avisa con la fila y no
graba.

#### Scenario: Fila seleccionada sin cantidades

- **WHEN** con `PRJ_FUTURO` el operador graba con una fila seleccionada con cantidad recibida 0 y
  cantidad a rechazar 0
- **THEN** ve "Debe cargar la cantidad recibida en la fila Nº …" y no se graba nada ni se muestra
  el reporte

### Requirement: Asignar depósito y centro de costo a todas las filas

Al elegir un depósito o un centro de costo en una fila, el formulario SHALL ofrecer copiarlo a todas
las filas de la grilla.

#### Scenario: Centro de costo para todas las filas

- **WHEN** el operador elige un centro de costo en una fila y acepta la consulta
- **THEN** todas las filas quedan con ese centro de costo

### Requirement: Nro Recepcion conservado al redibujar la grilla

El Nro Recepcion cargado en las filas SHALL mantenerse cuando la grilla se redibuja (asignar a todas
las filas, edición de total o de cantidad).

#### Scenario: Asignar depósito con Nro Recepcion cargado

- **WHEN** las filas tienen Nro Recepcion y el operador asigna un depósito a todas las filas
- **THEN** las filas conservan su Nro Recepcion

### Requirement: Cantidad recibida desde 0

Al cambiar "Cant. recibida" de una fila cuya cantidad anterior era 0, el formulario SHALL calcular
el total como Precio C.F × cantidad nueva.

#### Scenario: Cantidad de 0 a 2

- **WHEN** una fila con Precio C.F 50.000 y cantidad anterior 0 pasa a cantidad recibida 2
- **THEN** su total con IVA queda en 100.000, sin error

### Requirement: Error al grabar

Si `PROC_SET_DET_CIRCUITOS_COMP_JK3` o `generarRecepcionMercaderia` responden con error (excepción
del webservice o `RESULTADO` de error), el formulario SHALL mostrar el mensaje de error recibido,
no informar éxito, no mostrar el reporte y no redirigir a circuitos posibles.

#### Scenario: El procedure de recepción falla

- **WHEN** `PROC_GEN_RECEPCION_MERCADERIA` devuelve una excepción
- **THEN** el operador ve "Ocurrió un error al querer generar la recepción de mercadería" con el
  detalle del error, y el formulario no muestra "El proceso fue realizado con éxito" ni el reporte
