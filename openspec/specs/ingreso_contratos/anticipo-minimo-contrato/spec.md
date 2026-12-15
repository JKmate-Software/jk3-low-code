# anticipo-minimo-contrato Specification

## Purpose

Garantizar que en `ingreso_contratos` ningún producto se agregue al pre-contrato con un anticipo
menor al mínimo configurado (monto por plan o tarifa × condición de venta, o porcentaje de la
condición), y que el usuario vea el motivo del rechazo apenas carga el anticipo.

## Requirements


### Requirement: Mínimo efectivo de anticipo en el cálculo del financiamiento
`PROC_CALC_FINANCIAMIENTO_IV` SHALL calcular el mínimo efectivo de anticipo como el mayor entre:
- el monto mínimo configurado multiplicado por `CANTIDAD_CONTRATOS`. El monto es
  `PLANES_MODELOS_COND_VENTAS.MONTO_MIN_ANTICIPO` (por `COD_PLAN_VENTA_MODELO` y
  `COD_CONDICION_VENTA`) cuando el tipo de contrato tiene `TIPOS_CONTRATOS.CATEGORIA = 'Básico'`, y
  `LISTA_PRECIO_COND_VENTAS.MONTO_MIN_ANTICIPO` (por `COD_LISTA_PRECIO` y `COD_CONDICION_VENTA`) en
  los demás casos; sin fila o con valor nulo cuenta como 0;
- el anticipo que surge del porcentaje de la condición de venta, que ya se valida hoy: neto ×
  `CONDICIONES_VENTAS.ANTICIPO` / 100, redondeado a 2 decimales.

El SP SHALL devolver ese valor en la columna de salida `MONTO_MIN_ANTICIPO` siempre que el cálculo
llegue a evaluar el anticipo, aunque lo rechace. Si el anticipo recibido (vacío cuenta como 0) es
menor al mínimo efectivo, el SP SHALL devolver `RESULTADO = 0` con un `MENSAJE_ERROR`:
- si el mínimo lo fija el monto configurado, el mensaje informa el importe mínimo;
- si lo fija el porcentaje, se mantiene el texto actual: "El anticipo es menor al configurado en la
  condición de venta".

La validación "El anticipo es mayor al importe del producto" y el resto del cálculo no cambian. Los
parámetros de entrada del SP no cambian.

#### Scenario: Anticipo menor al monto mínimo de la tarifa
- **WHEN** el tipo de contrato no es "Básico", `LISTA_PRECIO_COND_VENTAS.MONTO_MIN_ANTICIPO = 5000`
  para la tarifa y condición elegidas, el porcentaje de la condición es 0, `CANTIDAD_CONTRATOS = 1`
  y se invoca `PROC_CALC_FINANCIAMIENTO_IV` con `ANTICIPO = 3000`
- **THEN** el SP devuelve `RESULTADO = 0`, un `MENSAJE_ERROR` que informa el mínimo de 5000 y
  `MONTO_MIN_ANTICIPO = 5000`

#### Scenario: Monto mínimo de plan modelo multiplicado por la cantidad de contratos
- **WHEN** el tipo de contrato es "Básico", `PLANES_MODELOS_COND_VENTAS.MONTO_MIN_ANTICIPO = 2000`,
  `CANTIDAD_CONTRATOS = 3` y `ANTICIPO = 5000`
- **THEN** el SP devuelve `RESULTADO = 0` y `MONTO_MIN_ANTICIPO = 6000`

#### Scenario: Anticipo igual o mayor al mínimo
- **WHEN** el anticipo es mayor o igual al mínimo efectivo y no supera el neto
- **THEN** el SP devuelve `RESULTADO = 1`, los mismos valores de financiamiento que antes del cambio
  y `MONTO_MIN_ANTICIPO` con el mínimo efectivo

#### Scenario: Manda el porcentaje de la condición de venta
- **WHEN** el porcentaje de la condición de venta da un anticipo de 8000, el monto mínimo
  configurado × cantidad es 5000 y `ANTICIPO = 6000`
- **THEN** el SP devuelve `RESULTADO = 0`, `MENSAJE_ERROR = 'El anticipo es menor al configurado en
  la condición de venta'` y `MONTO_MIN_ANTICIPO = 8000`

#### Scenario: Anticipo vacío con mínimo configurado
- **WHEN** `ANTICIPO` llega nulo y el mínimo efectivo es mayor a 0
- **THEN** el SP devuelve `RESULTADO = 0` y el `MENSAJE_ERROR` del mínimo

#### Scenario: Sin mínimo configurado
- **WHEN** no hay `MONTO_MIN_ANTICIPO` para la combinación elegida (sin fila, nulo o 0) y el
  porcentaje de la condición es 0
- **THEN** cualquier anticipo entre 0 y el neto se acepta, igual que hoy

### Requirement: Agregar producto bloqueado con anticipo menor al mínimo
Al hacer click en `BTN_ASIGNAR`, si el anticipo de `ENGANCHE_PESOS` es menor al mínimo efectivo,
`PROC_INS_CONTRATOS_ARTICULOS_IV` MUST NOT insertar filas en `PRE_CONTRATOS_ARTICULOS` y SHALL
devolver el `MENSAJE_ERROR` del cálculo, que el formulario muestra con `BSAlert()`.

#### Scenario: Agregar producto con anticipo insuficiente
- **WHEN** `ENGANCHE_PESOS` tiene un valor menor al mínimo efectivo y el usuario hace click en
  `BTN_ASIGNAR`
- **THEN** se muestra el `MENSAJE_ERROR` del mínimo, no se agrega ningún producto en
  `GRILLA_DESCUENTOS_2` y `BTN_ASIGNAR` vuelve a quedar habilitado

#### Scenario: Agregar producto con anticipo válido
- **WHEN** `ENGANCHE_PESOS` es mayor o igual al mínimo efectivo y el resto de los datos es válido
- **THEN** el producto se agrega como hoy

### Requirement: Rechazo del anticipo al editarlo
Cuando `ENGANCHE_PESOS` pierde el foco (evento BLUR) con `FORMA_DE_PAGO` seleccionada, el sistema
SHALL invocar `PROC_CALC_FINANCIAMIENTO_IV`. Si el SP devuelve `RESULTADO = 0`, el sistema SHALL
mostrar su `MENSAJE_ERROR` con `BSAlert()` y MUST NOT modificar `PRECIO_DE_LISTA`,
`PRECIO_PAQUETE`, `VALOR_DE_CUOTA`, `NRO_DE_PAGOS`, `SALDO_A_FINANCIAR`, `COMBO_MONEDA`,
`COD_MONEDA`, `PRECIO_TOTAL_FINANCIADO` ni `FECHA_PRIMER_PAGO`. Si la respuesta trae
`MONTO_MIN_ANTICIPO`, el sistema SHALL poner ese valor en `ENGANCHE_PESOS` y recalcular una sola
vez con él. Si ese segundo cálculo también es rechazado, el sistema SHALL mostrar el aviso sin volver
a recalcular. Si `RESULTADO = 1`, el sistema SHALL actualizar esos controles como hoy.

#### Scenario: Anticipo menor al mínimo
- **WHEN** el mínimo efectivo es 5000, el usuario escribe `3000` en `ENGANCHE_PESOS` y sale del
  control
- **THEN** se muestra el `MENSAJE_ERROR` del mínimo, `ENGANCHE_PESOS` pasa a `5000` y los controles
  del financiamiento quedan con los valores calculados para 5000 (no en cero ni vacíos)

#### Scenario: Anticipo mayor al neto
- **WHEN** el usuario carga en `ENGANCHE_PESOS` un valor mayor al neto del producto y sale del
  control
- **THEN** se muestra "El anticipo es mayor al importe del producto" y `ENGANCHE_PESOS` vuelve al
  mínimo efectivo, con el financiamiento recalculado

#### Scenario: Anticipo válido
- **WHEN** el usuario carga un anticipo entre el mínimo efectivo y el neto
- **THEN** no se muestra ningún aviso y los controles del financiamiento se actualizan con la
  respuesta del SP

#### Scenario: Error que no es del anticipo
- **WHEN** el SP rechaza por un motivo anterior a evaluar el anticipo (ej. "Falta ingresar el
  producto") y no devuelve `MONTO_MIN_ANTICIPO`
- **THEN** se muestra ese mensaje, `ENGANCHE_PESOS` conserva el valor cargado y no se recalcula

#### Scenario: Sin forma de pago
- **WHEN** `FORMA_DE_PAGO` está vacía y `ENGANCHE_PESOS` pierde el foco
- **THEN** se muestra "Debe seleccionar una forma de pago" y `ENGANCHE_PESOS` queda en 0, como hoy

### Requirement: Anticipo con importe decimal
`ENGANCHE_PESOS` SHALL ser un control de texto con la clase `jk_Moneda` y SHALL aceptar importes
con hasta 2 decimales. Un valor no numérico, negativo o con más de 2 decimales SHALL mostrar
"Debe ingresar un valor válido" y recalcular con anticipo 0, que queda sujeto al rechazo por mínimo
de la requirement anterior.

#### Scenario: Anticipo con decimales
- **WHEN** el usuario carga `1500.50` en `ENGANCHE_PESOS` y es mayor o igual al mínimo efectivo
- **THEN** se acepta y `PROC_CALC_FINANCIAMIENTO_IV` recibe `ANTICIPO = 1500.50`

#### Scenario: Anticipo no numérico
- **WHEN** el usuario carga `abc` en `ENGANCHE_PESOS` y sale del control
- **THEN** se muestra "Debe ingresar un valor válido" y se recalcula con anticipo 0; si el mínimo
  efectivo es mayor a 0, el anticipo vuelve al mínimo según la requirement anterior

### Requirement: Rechazo del cálculo al elegir la forma de pago
Al elegir un valor en `FORMA_DE_PAGO` (onSelectItem), el sistema SHALL precargar `ENGANCHE_PESOS`
con el `MONTO_MIN_ANTICIPO` de `PROC_GET_CONDICIONES_VENTAS_IV` y luego invocar
`PROC_CALC_FINANCIAMIENTO_IV`. Si el cálculo es rechazado, el sistema SHALL aplicar el mismo
tratamiento que al editar el anticipo: aviso, no pisar los controles y restaurar el mínimo efectivo
recalculando una sola vez.

#### Scenario: Precarga cuando manda el porcentaje
- **WHEN** el usuario elige una forma de pago cuyo `MONTO_MIN_ANTICIPO` precargado es menor que el
  anticipo exigido por el porcentaje de la condición
- **THEN** se muestra el aviso del porcentaje, `ENGANCHE_PESOS` pasa al mínimo efectivo devuelto por
  el SP y el financiamiento queda calculado con ese valor

#### Scenario: Precarga válida
- **WHEN** el usuario elige una forma de pago y el monto precargado cumple el mínimo efectivo
- **THEN** no se muestra aviso y el financiamiento se calcula como hoy
