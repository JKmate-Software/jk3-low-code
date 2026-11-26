# cargar_inhumacion_de_extin_web/estado-contrato-al-inhumar Specification

## Purpose

Define qué estado de contrato (`CONTRATOS.COD_ESTADO_CONTRATO`) queda después de cargar una
inhumación con `CARGAR_INHUMACION_DE_EXTIN_WEB` en Tepic, y garantiza que un contrato inhumado nunca
quede sin estado.

## Requirements

### Requirement: Estado del contrato después de la inhumación

Con el precompilador `PRJ_TEPIC`, `CARGAR_INHUMACION_DE_EXTIN_WEB` SHALL dejar el contrato inhumado
con un estado de `ESTADOS_CONTRATOS` según los lugares que le queden:

- con algún lugar disponible para inhumar: 2001 "PARCIALMENTE OTORGADO", el valor de la macro
  `ESTCONPARU` de `CONFIGURACION_GENERAL`, y otorgamiento 4 "Parcialmente Otorgado";
- sin lugares disponibles: 2000 "OTORGADO", el valor de la macro `ESTUTICONT`, y el otorgamiento
  marcado como otorgado.

#### Scenario: Inhumación en un contrato que conserva lugares
- **WHEN** se carga con `CARGAR_INHUMACION_DE_EXTIN_WEB` una inhumación en un contrato que después
  sigue teniendo lugares con `ESTADOS_LUGARES.DISPONIBLE_INHUMAR` = 1
- **THEN** `CONTRATOS.COD_ESTADO_CONTRATO` queda en 2001 y `COD_ESTADO_OTORGAMIENTO` en 4

#### Scenario: Inhumación que ocupa el último lugar
- **WHEN** se carga una inhumación que deja el contrato sin lugares disponibles
- **THEN** `CONTRATOS.COD_ESTADO_CONTRATO` queda en 2000

### Requirement: Macro del estado parcialmente otorgado

`CONFIGURACION_GENERAL` SHALL tener la macro `ESTCONPARU` con `VALOR_NUMERICO` = 2001, en tepic-prod
y en DESARROLLO.

#### Scenario: Macro presente
- **WHEN** se consulta `CONFIGURACION_GENERAL` con `MACRO` = 'ESTCONPARU'
- **THEN** hay exactamente una fila, con `VALOR_NUMERICO` = 2001 y `TABLA_REFERENCIA` =
  'ESTADOS_CONTRATOS'

### Requirement: Contratos sin estado corregidos

Ningún contrato SHALL quedar con `CONTRATOS.COD_ESTADO_CONTRATO` NULL por una inhumación. Los que
quedaron así antes de este cambio SHALL corregirse según su estado de otorgamiento:

- otorgamiento 4 "Parcialmente Otorgado" → 2001 "PARCIALMENTE OTORGADO";
- otorgamiento 3 "Otorgado" → 2000 "OTORGADO".

Los contratos 114561, 117095 y 133725, restaurados a 2014 "VIGENTE" en tepic-prod, SHALL quedar en
2001 si tienen otorgamiento 4.

#### Scenario: Sin contratos sin estado
- **WHEN** se cuenta en `CONTRATOS` las filas con `COD_ESTADO_CONTRATO` NULL, después de aplicar la
  corrección
- **THEN** el resultado es 0, en tepic-prod y en DESARROLLO

#### Scenario: Contrato inhumado restaurado a vigente
- **WHEN** se consulta el contrato 114561 en tepic-prod después de la corrección
- **THEN** `COD_ESTADO_CONTRATO` es 2001 y `COD_ESTADO_OTORGAMIENTO` es 4

#### Scenario: Reporte de ISR de 2025 sin cambios
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` en tepic-prod después de
  la corrección
- **THEN** devuelve 21.367 filas con las mismas sumas de importes que antes (saldo 147.982.798,96;
  cancelación 97.745.860,65 / 6.201.420,02)
