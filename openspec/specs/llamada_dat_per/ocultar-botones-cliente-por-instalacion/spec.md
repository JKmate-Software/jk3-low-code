# ocultar-botones-cliente-por-instalacion Specification

## Purpose

Define cuándo los botones de alta/edición de cliente y solicitante del formulario Llamadas Datos
Personales (`llamada_dat_per`) deben quedar ocultos según la instalación activa, para que un operador
de PRJ_PLENITUD no pueda crear ni modificar el cliente desde esta pantalla.

## Requirements

### Requirement: Ocultar botones de cliente/solicitante en PRJ_PLENITUD

El sistema SHALL ocultar los controles `btnNuevoSolicitante`, `btnNuevoCliente` y `btnModDifunto` del
formulario `llamada_dat_per` cuando la instalación activa sea `PRJ_PLENITUD`.

#### Scenario: Instalación PRJ_PLENITUD oculta los tres botones
- **WHEN** se carga el formulario `llamada_dat_per` (evento `onLoad`) y la instalación activa es
  `PRJ_PLENITUD`
- **THEN** los controles `btnNuevoSolicitante` y `btnNuevoCliente` quedan ocultos
- **AND** el panel `divModDifunto` (que contiene a `btnModDifunto`) queda oculto

### Requirement: Otras instalaciones mantienen el comportamiento actual

El sistema SHALL mantener visibles y operativos los controles `btnNuevoSolicitante`,
`btnNuevoCliente` y `btnModDifunto` (este último sujeto a su lógica de visibilidad existente vía
`divModDifunto`) en cualquier instalación distinta de `PRJ_PLENITUD`.

#### Scenario: Instalación sin PRJ_PLENITUD no cambia nada
- **WHEN** se carga el formulario `llamada_dat_per` (evento `onLoad`) y la instalación activa no es
  `PRJ_PLENITUD`
- **THEN** `btnNuevoSolicitante` y `btnNuevoCliente` se muestran igual que hoy
- **AND** `divModDifunto`/`btnModDifunto` siguen mostrándose u ocultándose según su lógica existente
  (`CONTROL_FORM_10038922_CLICK`, `FORM_SCRIPTS.js`), sin interferencia del chequeo de instalación
