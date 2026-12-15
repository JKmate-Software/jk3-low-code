# presupuesto-periodos-pago Specification

## Purpose

Define cómo el formulario asignar_periodo_pago_compras calcula el saldo a presupuestar de cada línea de orden de compra abierta y cómo ese saldo se asigna a períodos de pago, en forma masiva o desde el modal del comprobante.

## Requirements

### Requirement: Saldo a presupuestar con IVA incluido
`PROC_GEN_DET_COM_PROV_PRESUP` SHALL calcular `SALDO_MONTO` de cada línea de `DET_COMPROBANTES_PROVEEDORES` como la cantidad pendiente (`CANTIDAD` menos lo asociado en `DET_COMPROBANTES_PROV_ASOC`) por el total unitario con IVA (`TOTAL / CANTIDAD`), no por `IMPORTE` (precio unitario neto).

#### Scenario: OC sin entregas con IVA 10%
- **WHEN** una línea de orden de compra tiene `CANTIDAD` 1, `IMPORTE` 1.090.909,09 y `TOTAL` 1.200.000, sin cantidades asociadas, y se ejecuta `BTN_LISTAR_CLICK` (`listarOrdenesCompra()`)
- **THEN** la fila de `grilla_ordenescompra` trae `SALDO_MONTO` 1.200.000

#### Scenario: OC con entrega parcial
- **WHEN** una línea tiene `CANTIDAD` 2 y `TOTAL` 1.000.000, y `DET_COMPROBANTES_PROV_ASOC` registra 1 unidad asociada
- **THEN** `SALDO_MONTO` es 500.000 (1 unidad pendiente por 500.000 con IVA)

#### Scenario: Línea exenta
- **WHEN** una línea exenta tiene `TOTAL` igual a `CANTIDAD * IMPORTE`
- **THEN** `SALDO_MONTO` es igual al saldo de cantidad por `IMPORTE`, sin variación respecto del cálculo anterior

### Requirement: Asignación masiva por el total con IVA
El botón "Asignar períodos" (`ASIGNAR_PERIODOS_CLICK`, `PROC_ASIG_PER_PAGO_SEMI_PRESU`) SHALL presupuestar en el período elegido el `SALDO_MONTO` con IVA menos lo ya presupuestado (`MONTO_PRESUPUESTADO`) de cada fila seleccionada.

#### Scenario: Asignar una OC sin presupuesto previo
- **WHEN** el usuario selecciona en `grilla_ordenescompra` la línea de una OC de total 1.200.000 sin períodos cargados, elige un `periodo_pago` y pulsa "Asignar períodos"
- **THEN** se inserta en `DET_COMP_PROV_PERIODOS_PAGOS` un registro de `MONTO` 1.200.000 para ese período y la columna de monto presupuestado de la grilla muestra 1.200.000

### Requirement: Total pendiente del modal con IVA
Al abrir el modal "Periodos del comprobante" (`EDITAR_COMP_CLICK`), el control `monto_saldo` ("Total pendiente") SHALL mostrar el `SALDO_MONTO` con IVA de la línea seleccionada.

#### Scenario: Abrir el modal de una OC de 1.200.000
- **WHEN** el usuario selecciona la línea de una OC de total 1.200.000 y abre el modal
- **THEN** `monto_saldo` muestra Gs. 1.200.000

### Requirement: Validación numérica del monto en el modal
`guardarPeriodo()` SHALL rechazar con `BSAlert("Monto no puede ser mayor al total pendiente")`, sin llamar a `PROC_INS_DET_COMP_PRESU`, un `modalperioMonto` cuyo valor numérico supere el de `monto_saldo`, comparando números y no texto.

#### Scenario: Monto con menos dígitos pero mayor en texto
- **WHEN** `monto_saldo` es 1.200.000 y el usuario ingresa 900.000 en `modalperioMonto` y pulsa "Guardar"
- **THEN** el período se guarda (900.000 no supera 1.200.000), aunque como texto "900000" sea mayor que "1200000"

#### Scenario: Monto mayor al total pendiente
- **WHEN** `monto_saldo` es 1.200.000 y el usuario ingresa 1.500.000 y pulsa "Guardar"
- **THEN** se muestra "Monto no puede ser mayor al total pendiente" y no se llama a `PROC_INS_DET_COMP_PRESU`

### Requirement: Monto sugerido en el modal
Al cargar la grilla del modal "Periodos del comprobante" (`cargarGridModalPeriodo()`: al abrirlo con `EDITAR_COMP_CLICK` y después de guardar o eliminar un período), el control `modalperioMonto` SHALL mostrar lo que falta presupuestar: `monto_saldo` menos `monto_acumulado`, redondeado a 2 decimales y nunca negativo. No SHALL conservar el valor que quedó de una línea anterior.

#### Scenario: Abrir una línea sin períodos
- **WHEN** el usuario abre el modal de la línea 2 de O-0001-00005366 (Total pendiente 8.800.000, sin períodos), habiendo escrito antes 700.000 en Monto para otra línea
- **THEN** `modalperioMonto` muestra 8.800.000

#### Scenario: Abrir una línea con un período parcial
- **WHEN** el usuario abre el modal de una línea con Total pendiente 600.000 y un período de 100.000 cargado
- **THEN** `modalperioMonto` muestra 500.000

#### Scenario: Línea totalmente presupuestada
- **WHEN** el monto acumulado es igual al Total pendiente
- **THEN** `modalperioMonto` muestra 0

#### Scenario: Después de guardar un período
- **WHEN** el usuario guarda 300.000 en una línea con Total pendiente 800.000 sin períodos previos
- **THEN** tras "Proceso realizado con exito!", `modalperioMonto` muestra 500.000
