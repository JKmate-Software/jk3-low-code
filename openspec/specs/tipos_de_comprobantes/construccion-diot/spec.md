# construccion-diot Specification

## Purpose

Permite ver y editar desde el ABM de tipos de comprobantes la marca `ES_CONSTRUCCION_DIOT`, que identifica los
tipos de comprobante de construcción con tratamiento especial en la exportación DIOT de Tepic.

## Requirements

### Requirement: Checkbox "Construcción (DIOT)" en el ABM
El formulario `abm/tipos_de_comprobantes` (proceso 100841006) SHALL mostrar un checkbox "Construcción (DIOT)"
(`CHK_ES_CONSTRUCCION_DIOT`) ligado a `TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT`. Al abrir un tipo SHALL reflejar
el valor guardado y al insertar o modificar SHALL grabarlo (1 tildado, 0 destildado). Un valor nulo se muestra
destildado.

#### Scenario: Tipo con la marca
- **WHEN** se abre en `abm/tipos_de_comprobantes` un tipo con `ES_CONSTRUCCION_DIOT` = 1
- **THEN** el checkbox `CHK_ES_CONSTRUCCION_DIOT` aparece tildado

#### Scenario: Tipo sin la marca
- **WHEN** se abre un tipo con `ES_CONSTRUCCION_DIOT` = 0 o nulo
- **THEN** el checkbox `CHK_ES_CONSTRUCCION_DIOT` aparece destildado

#### Scenario: Cambiar la marca
- **WHEN** se tilda `CHK_ES_CONSTRUCCION_DIOT` en un tipo sin marca y se graba, y después se lo destilda y se graba
- **THEN** `TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT` queda en 1 después del primer grabado y en 0 después del segundo

### Requirement: Checkbox visible solo para Tepic
El checkbox `CHK_ES_CONSTRUCCION_DIOT` SHALL verse solo cuando el precompilador `PRJ_TEPIC` está activo. Sin él,
`FORM_SCRIPTS` SHALL ocultarlo y el ABM SHALL funcionar igual que antes del cambio.

#### Scenario: Instalación con PRJ_TEPIC
- **WHEN** se abre `abm/tipos_de_comprobantes` con `existePrecompilador("PRJ_TEPIC")` verdadero
- **THEN** el checkbox `CHK_ES_CONSTRUCCION_DIOT` se ve en el panel de opciones `CONTROL_FORM_10084112`, junto a
  "IVA no computable" (`CONTROL_FORM_1708632`)

#### Scenario: Instalación sin PRJ_TEPIC
- **WHEN** se abre `abm/tipos_de_comprobantes` sin el precompilador `PRJ_TEPIC`
- **THEN** `FORM_SCRIPTS` oculta `CHK_ES_CONSTRUCCION_DIOT` y el alta o modificación de un tipo graba igual que
  antes
