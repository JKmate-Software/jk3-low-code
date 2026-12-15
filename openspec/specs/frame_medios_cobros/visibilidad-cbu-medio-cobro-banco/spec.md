# visibilidad-cbu-medio-cobro-banco Specification

## Purpose

Define qué instalaciones (según precompilador) ven y pueden cargar el campo CBU
(`FRAME_MODCOBRO_BAN_CBU`) en el panel Bancos del Frame Medios Cobro (`abm/frame_medios_cobros`),
y en todos los formularios que lo embeben.

## Requirements

### Requirement: CBU visible para PRJ_ARGENTINA, PRJ_ROVIEDO y PRJ_FUTURO
Al inicializarse `abm/frame_medios_cobros` (evento `FORM_SCRIPTS`), el sistema SHALL mostrar el
campo `FRAME_MODCOBRO_BAN_CBU` del panel `FRAME_MODCOBRO_BAN_PANEL` cuando la instalación tenga
al menos uno de los precompiladores `PRJ_ARGENTINA`, `PRJ_ROVIEDO` o `PRJ_FUTURO`.

#### Scenario: Instalación con PRJ_FUTURO elige medio de cobro Bancos
- **WHEN** en una instalación con `PRJ_FUTURO` se abre `abm/cambio_medio_cobro` (o cualquier
  formulario que embeba `abm/frame_medios_cobros`) y se elige un medio de cobro Bancos
- **THEN** el campo `FRAME_MODCOBRO_BAN_CBU` se ve en el panel `FRAME_MODCOBRO_BAN_PANEL` y se
  puede editar

#### Scenario: Instalación con PRJ_ARGENTINA
- **WHEN** en una instalación con `PRJ_ARGENTINA` se elige un medio de cobro Bancos
- **THEN** el campo `FRAME_MODCOBRO_BAN_CBU` se ve igual que antes del cambio

#### Scenario: Instalación con PRJ_ROVIEDO
- **WHEN** en una instalación con `PRJ_ROVIEDO` se elige un medio de cobro Bancos
- **THEN** el campo `FRAME_MODCOBRO_BAN_CBU` se ve igual que antes del cambio

### Requirement: CBU oculto sin ninguno de esos precompiladores
Cuando la instalación no tenga `PRJ_ARGENTINA`, `PRJ_ROVIEDO` ni `PRJ_FUTURO`, el sistema SHALL
ocultar el campo `FRAME_MODCOBRO_BAN_CBU` (con su etiqueta) en el panel Bancos.

#### Scenario: Instalación sin precompiladores de CBU
- **WHEN** en una instalación sin `PRJ_ARGENTINA`, `PRJ_ROVIEDO` ni `PRJ_FUTURO` se elige un medio
  de cobro Bancos
- **THEN** el campo `FRAME_MODCOBRO_BAN_CBU` y su etiqueta no se muestran

### Requirement: El CBU cargado se guarda y se recupera
Para un medio de cobro Bancos, el sistema SHALL enviar el valor de `FRAME_MODCOBRO_BAN_CBU` como
`CBU` al guardar y SHALL mostrar el `CBU` guardado al volver a cargar ese medio de cobro.

#### Scenario: Guardar y reabrir un medio de cobro Bancos con CBU en PRJ_FUTURO
- **WHEN** en una instalación con `PRJ_FUTURO` se carga un CBU en `FRAME_MODCOBRO_BAN_CBU`, se
  guarda el medio de cobro Bancos y luego se vuelve a abrir
- **THEN** `FRAME_MODCOBRO_BAN_CBU` muestra el CBU guardado

### Requirement: Sin validación nueva de CBU
El sistema SHALL NOT exigir el CBU para guardar un medio de cobro Bancos en una instalación con
`PRJ_FUTURO` sin `PRJ_ARGENTINA`: la obligatoriedad del CBU sigue limitada a `PRJ_ARGENTINA`.

#### Scenario: Guardar sin CBU en PRJ_FUTURO
- **WHEN** en una instalación con `PRJ_FUTURO` (sin `PRJ_ARGENTINA`) se guarda un medio de cobro
  Bancos con `FRAME_MODCOBRO_BAN_CBU` vacío
- **THEN** el guardado no se bloquea por falta de CBU
