# edicion-total-linea Specification

## Purpose

Permite que en `recepcion_mercaderia` (1002011643) el operador cargue el total con IVA de una línea
de la grilla `ORDENES_COMPRAS` y que el formulario derive de ese total el neto, el IVA y los precios
unitarios con los que se graba la recepción, igual que `generar_orden_compra` (1002011641).

## Requirements

### Requirement: La columna Total de la grilla es editable

La columna "Total con IVA" (`SUBTOTAL`, `CONTROL_GRID_100202446_21`) de la grilla `ORDENES_COMPRAS` SHALL
aceptar la carga de un importe por parte del operador en cada fila.

#### Scenario: Edición del total de una línea

- **WHEN** el operador carga las órdenes de compra con "Cargar datos" y hace clic en la celda
  "Total con IVA" de una fila
- **THEN** puede escribir un importe nuevo en esa celda

### Requirement: Recálculo de la línea a partir del total ingresado

Al salir de la celda "Total con IVA" con un importe mayor a 0 y una cantidad recibida (`CANTIDAD_A_APROBAR`)
mayor a 0, el formulario SHALL obtener neto, IVA e impuesto de ese total con el webservice
`JKMT_TOTAL_IMPORTE_ART_PROV` (artículo, proveedor y fecha del día de la fila) y dejar en la fila:
`SUBTOTAL` = total ingresado, `NETO`, `IVA` e `IMPUESTO` del webservice,
`PRECIO_COMPRA` = neto / cantidad recibida y `PRECIO_COMPRA_FINAL` = total / cantidad recibida.

#### Scenario: Total con IVA 10 %

- **WHEN** en una fila con `CANTIDAD_A_APROBAR` = 6 de un artículo con IVA 10 % el operador escribe
  6.210.000 en "Total con IVA" y sale de la celda
- **THEN** la fila queda con `SUBTOTAL` = 6.210.000, `NETO` ≈ 5.645.454,55, `IVA` ≈ 564.545,45,
  "Precio Compra" ≈ 940.909,09 y "Precio C.F" = 1.035.000

#### Scenario: Cambio de cantidad después de editar el total

- **WHEN** después de editar el total de la fila a 6.210.000 con 6 unidades el operador cambia
  "Cant. recibida" a 3
- **THEN** el total de la fila pasa a 3.105.000 (se conserva el total unitario ingresado)

### Requirement: La recepción se graba con el total ingresado

El comprobante que genera `BTNGENERARORDENCOMPRA` SHALL tomar para cada línea editada el
`PRECIO_COMPRA_FINAL` recalculado, de modo que la línea de `DET_COMPROBANTES_PROVEEDORES` quede con
`TOTAL` = total ingresado (con la tolerancia de redondeo del cálculo de impuestos).

#### Scenario: Grabar una línea con total editado

- **WHEN** el operador edita el total de una fila seleccionada a 6.210.000 (6 unidades) y graba
- **THEN** la línea del comprobante de recepción queda con `CANTIDAD` = 6 y `TOTAL` = 6.210.000

### Requirement: El total de cabecera refleja el total editado

Después de recalcular la fila, el campo Total de la cabecera (`lblTotal`) SHALL mostrar la suma de
los `SUBTOTAL` de las filas seleccionadas.

#### Scenario: Fila seleccionada con total editado

- **WHEN** hay dos filas seleccionadas con totales 1.000.000 y 2.000.000 y el operador cambia la
  segunda a 2.500.000
- **THEN** el Total de la cabecera muestra 3.500.000

### Requirement: Total inválido

Si el importe ingresado está vacío, no es un número, es menor o igual a 0, o la cantidad recibida
de la fila es 0, el formulario SHALL avisar con un mensaje y dejar la fila con los valores que tenía
antes de la edición. Si `JKMT_TOTAL_IMPORTE_ART_PROV` falla o no devuelve datos, SHALL avisar con un
mensaje y tampoco modificar la fila.

#### Scenario: Total en cero

- **WHEN** el operador escribe 0 en "Total con IVA" y sale de la celda
- **THEN** ve un mensaje que indica que el total debe ser mayor a 0 y la fila conserva su total,
  "Precio Compra" y "Precio C.F" anteriores

#### Scenario: Cantidad recibida en cero

- **WHEN** la fila tiene "Cant. recibida" = 0 y el operador edita el total
- **THEN** ve un mensaje que indica que primero hay que cargar la cantidad recibida y la fila no
  cambia

#### Scenario: El webservice no devuelve importes

- **WHEN** `JKMT_TOTAL_IMPORTE_ART_PROV` no devuelve filas para el artículo
- **THEN** el operador ve un mensaje de error y la fila conserva sus valores anteriores
