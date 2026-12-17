## ADDED Requirements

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

## MODIFIED Requirements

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
