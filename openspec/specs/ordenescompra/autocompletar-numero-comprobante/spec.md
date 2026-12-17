# autocompletar-numero-comprobante Specification

## Purpose

Define cómo el formulario `ordenescompra` (1002011537) completa con ceros a la izquierda los tres cuerpos
del número de comprobante del control `NROTALONARIO` al perder el foco, según la rama de precompilador y
la modalidad, para que el operador no tenga que tipear los ceros.

## Requirements

### Requirement: Completado con ceros al perder el foco

Cuando `NRO_COMPROBANTE_EMPRESA_NROTALONARIO`, `NRO_COMPROBANTE_PUNTO_NROTALONARIO` o
`NRO_COMPROBANTE_VALOR_NROTALONARIO` pierde el foco y su valor (sin espacios) contiene solo dígitos y no
supera el largo destino de esa caja, el formulario SHALL completarlo con ceros a la izquierda hasta ese
largo, en todas las ramas de precompilador y todas las modalidades.

#### Scenario: Resto de las ramas en factura de proveedor
- **WHEN** en una base con `PRJ_ARGENTINA` (o sin precompilador de país), con modalidad
  `FACTURACIONPROVEEDORES`, el operador carga `1`, `5` y `123` y sale de cada caja
- **THEN** las cajas muestran `1`, `0005` y `00000123`

#### Scenario: Valor ya completo
- **WHEN** el valor de la caja ya tiene el largo destino (ej. `0005` en el punto, largo 4)
- **THEN** la caja queda igual

### Requirement: Largos por rama en comprobantes de proveedor

Con modalidad `FACTURACIONPROVEEDORES`, `NOTACREDITO` o `NOTADEBITO`, los largos destino (empresa-punto-
número) MUST ser: `PRJ_HONDURAS` 3-3-8, `PRJ_SANTA_ROSA` 3-3-9, `PRJ_PLENITUD` 1-4-8, `PRJ_PARAGUAY`
3-3-7, `PRJ_ECUADOR` 3-3-9 y cualquier otra base 1-4-8. Si hay más de uno, vale el primero en ese orden.

#### Scenario: Paraguay
- **WHEN** en `PRJ_PARAGUAY`, con modalidad `FACTURACIONPROVEEDORES`, el operador carga `1`, `2` y `345`
  y sale de cada caja
- **THEN** las cajas muestran `001`, `002` y `0000345`
- **AND** al salir del número se ejecuta la validación de Paraguay como antes (`validarCompParaguay`)

#### Scenario: Santa Rosa al salir de la caja
- **WHEN** en `PRJ_SANTA_ROSA`, con modalidad `NOTADEBITO`, el operador carga `1`, `1` y `77` y sale de
  cada caja
- **THEN** las cajas muestran `001`, `001` y `000000077` sin necesidad de grabar

#### Scenario: Ecuador
- **WHEN** en `PRJ_ECUADOR`, con modalidad `NOTACREDITO`, el operador carga `1`, `1` y `9`
- **THEN** las cajas muestran `001`, `001` y `000000009`

#### Scenario: Plenitud tiene prioridad sobre Paraguay
- **WHEN** la base tiene `PRJ_PLENITUD` y `PRJ_PARAGUAY`, con modalidad `FACTURACIONPROVEEDORES`, y el
  operador carga `1`, `1` y `5`
- **THEN** las cajas muestran `1`, `0001` y `00000005`

#### Scenario: Honduras sin cambios
- **WHEN** en `PRJ_HONDURAS`, con modalidad `FACTURACIONPROVEEDORES`, el operador carga `1`, `1` y
  `2106054`
- **THEN** las cajas muestran `001`, `001` y `02106054` (igual que hoy)

### Requirement: Largos en orden de compra y nota de pedido

Con modalidad `ORDENCOMPRA` o `NOTAPEDIDO`, los largos destino MUST ser 1-4-8 en todas las ramas de
precompilador, que es el formato del talonario propio (`L-PPPP-NNNNNNNN`).

#### Scenario: Nota de pedido en Honduras
- **WHEN** en `PRJ_HONDURAS`, con modalidad `NOTAPEDIDO`, el punto queda en `11` y el operador sale de la
  caja
- **THEN** la caja muestra `0011` y el número se graba con formato `'P-0011-NNNNNNNN'`

#### Scenario: Orden de compra en Paraguay
- **WHEN** en `PRJ_PARAGUAY`, con modalidad `ORDENCOMPRA`, el operador carga `3` en el número
- **THEN** la caja muestra `00000003`

### Requirement: Valores que no se completan

El formulario MUST dejar sin cambios una caja vacía o una cuyo valor supere el largo destino; y, salvo en
la rama `PRJ_PLENITUD` (ver "Números alfanuméricos en Plenitud"), también una que contenga algún carácter
que no sea dígito. La validación existente del número es la que la rechaza al validar o grabar.

#### Scenario: Letra del talonario
- **WHEN** la caja `NRO_COMPROBANTE_EMPRESA_NROTALONARIO` contiene `P` o `A` y pierde el foco
- **THEN** conserva `P` o `A`

#### Scenario: Valor más largo que el destino
- **WHEN** en `PRJ_PLENITUD` la caja de la letra contiene `12` y pierde el foco
- **THEN** conserva `12` (ya no se trunca al último carácter)

#### Scenario: Número alfanumérico más largo que el destino en Plenitud
- **WHEN** en `PRJ_PLENITUD` el operador carga `FEVE12345` (9 caracteres) en
  `NRO_COMPROBANTE_VALOR_NROTALONARIO` y sale de la caja
- **THEN** conserva `FEVE12345` (no se trunca a 8)

#### Scenario: Letras fuera de Plenitud
- **WHEN** en `PRJ_HONDURAS`, con modalidad `FACTURACIONPROVEEDORES`, o en una base sin precompilador de
  país, el operador carga `FE221` en `NRO_COMPROBANTE_VALOR_NROTALONARIO` y sale de la caja
- **THEN** conserva `FE221`

#### Scenario: Caja vacía
- **WHEN** la caja del número queda vacía y pierde el foco
- **THEN** sigue vacía

### Requirement: Números alfanuméricos en Plenitud

En una base con `PRJ_PLENITUD`, cuando `NRO_COMPROBANTE_EMPRESA_NROTALONARIO`,
`NRO_COMPROBANTE_PUNTO_NROTALONARIO` o `NRO_COMPROBANTE_VALOR_NROTALONARIO` pierde el foco y su valor
(sin espacios) no está vacío y no supera el largo destino de esa caja, el formulario SHALL completarlo
con ceros a la izquierda hasta ese largo aunque contenga letras. Aplica en todas las modalidades, salvo
que en `FACTURACIONPROVEEDORES`, `NOTACREDITO` o `NOTADEBITO` la base tenga además una rama con
prioridad sobre Plenitud (`PRJ_HONDURAS`, `PRJ_SANTA_ROSA`), en cuyo caso vale lo de esa rama.

#### Scenario: Factura de proveedor con letras
- **WHEN** en `PRJ_PLENITUD`, con modalidad `FACTURACIONPROVEEDORES`, el operador carga `FEVE221` en
  `NRO_COMPROBANTE_VALOR_NROTALONARIO` y sale de la caja
- **THEN** la caja muestra `0FEVE221`

#### Scenario: Número mixto más corto
- **WHEN** en `PRJ_PLENITUD`, con modalidad `NOTACREDITO`, el operador carga `FE247` en
  `NRO_COMPROBANTE_VALOR_NROTALONARIO` y sale de la caja
- **THEN** la caja muestra `000FE247`

#### Scenario: Orden de compra en Plenitud
- **WHEN** en `PRJ_PLENITUD`, abierto desde "ordenes de compra" (sin modalidad), el operador carga
  `FE295` en `NRO_COMPROBANTE_VALOR_NROTALONARIO` y sale de la caja
- **THEN** la caja muestra `000FE295`

#### Scenario: Número solo con dígitos en Plenitud
- **WHEN** en `PRJ_PLENITUD`, con modalidad `FACTURACIONPROVEEDORES`, el operador carga `221` y sale de
  la caja
- **THEN** la caja muestra `00000221` (igual que hoy)