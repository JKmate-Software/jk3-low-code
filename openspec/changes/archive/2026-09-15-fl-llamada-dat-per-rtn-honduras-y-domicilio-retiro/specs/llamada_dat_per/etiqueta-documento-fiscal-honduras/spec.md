## Purpose

Define el label que se muestra para el campo de documento fiscal del cliente y del solicitante
en `abm/llamada_dat_per` cuando el precompilador de proyecto activo es `PRJ_HONDURAS`.

## ADDED Requirements

### Requirement: Label RTN para PRJ_HONDURAS
Con `PRJ_HONDURAS` activo, los labels `#lblRucCli` (documento fiscal del cliente) y `#lblRucSol`
(documento fiscal del solicitante) SHALL mostrar "RTN", siguiendo el mismo patrón que las
variantes existentes (`PRJ_MEXICO` -> "RFC", `PRJ_ARGENTINA` -> "CUIT", `PRJ_COLOMBIA` -> "NIT").
El label SHALL incluir el sufijo `" *"` cuando el campo sea requerido, igual que las demás
variantes.

#### Scenario: PRJ_HONDURAS con campo requerido
- **WHEN** el evento `FORM_ONLOAD` de `abm/llamada_dat_per` (codProceso `100384994`) se ejecuta con
  `PRJ_HONDURAS` activo y el campo de documento marcado como requerido (`lblReqDoc` = "1")
- **THEN** `#lblRucCli` y `#lblRucSol` muestran "RTN *"

#### Scenario: PRJ_HONDURAS con campo no requerido
- **WHEN** el evento `FORM_ONLOAD` de `abm/llamada_dat_per` (codProceso `100384994`) se ejecuta con
  `PRJ_HONDURAS` activo y el campo de documento no marcado como requerido
- **THEN** `#lblRucCli` y `#lblRucSol` muestran "RTN" (sin el sufijo `" *"`)

#### Scenario: Otras variantes de PRJ no cambian
- **WHEN** el evento `FORM_ONLOAD` de `abm/llamada_dat_per` (codProceso `100384994`) se ejecuta con
  `PRJ_MEXICO`, `PRJ_ARGENTINA`, `PRJ_COLOMBIA` activo, o ninguno de los precompiladores anteriores
- **THEN** `#lblRucCli` y `#lblRucSol` siguen mostrando "RFC", "CUIT", "NIT" o "RUC" respectivamente,
  sin cambios respecto del comportamiento previo
