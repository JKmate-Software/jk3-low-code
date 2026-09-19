# obligatoriedad-apellido-materno-por-prj Specification

## Purpose

Define para qué proyectos (PRJ) los campos "Apellido materno" y "Dirección" del prospecto son obligatorios en `frame_editar_prospecto_crm`, y cómo se refleja esa obligatoriedad en el label de cada control.

## Requirements

### Requirement: Apellido materno opcional por defecto
El control `FRAME_PROSPECTO_txtApellidoMaterno` del formulario `abm/frame_editar_prospecto_crm` SHALL mostrar su label sin asterisco ("Apellido materno") y SHALL permitir guardar el prospecto con ese campo vacío, para cualquier PRJ activo salvo `PRJ_JVA`.

#### Scenario: Guardar prospecto sin apellido materno en un PRJ genérico
- **WHEN** el precompilador activo no es `PRJ_JVA` (por ejemplo `PRJ_ROVIEDO`, `PRJ_PY_JDPAZ`, o cualquier otro) y el usuario deja vacío `FRAME_PROSPECTO_txtApellidoMaterno` al hacer clic en `FRAME_PROSPECTO_BGUARDAR`
- **THEN** el label del control muestra "Apellido materno" sin asterisco y el prospecto se guarda correctamente vía `setProspeccionMovilB_2`, sin mostrar el alert "Debe indicar el apellido materno del prospecto"

### Requirement: Apellido materno obligatorio para PRJ_JVA
El control `FRAME_PROSPECTO_txtApellidoMaterno` SHALL mostrar su label con asterisco ("Apellido materno*") y SHALL impedir guardar el prospecto con ese campo vacío cuando el precompilador activo es `PRJ_JVA`.

#### Scenario: Intentar guardar prospecto sin apellido materno en PRJ_JVA
- **WHEN** el precompilador activo es `PRJ_JVA` y el usuario deja vacío `FRAME_PROSPECTO_txtApellidoMaterno` al hacer clic en `FRAME_PROSPECTO_BGUARDAR`
- **THEN** el sistema muestra el alert "Debe indicar el apellido materno del prospecto" y no invoca `setProspeccionMovilB_2`

#### Scenario: Guardar prospecto con apellido materno cargado en PRJ_JVA
- **WHEN** el precompilador activo es `PRJ_JVA` y el usuario carga un valor en `FRAME_PROSPECTO_txtApellidoMaterno` antes de hacer clic en `FRAME_PROSPECTO_BGUARDAR`
- **THEN** el prospecto se guarda correctamente vía `setProspeccionMovilB_2`, enviando ese valor en el parámetro `APELLIDO_MATERNO`

### Requirement: Dirección opcional por defecto
El control `FRAME_PROSPECTO_txtDireccion` del formulario `abm/frame_editar_prospecto_crm` SHALL mostrar su label sin asterisco ("Dirección") y SHALL permitir guardar el prospecto con ese campo vacío, para cualquier PRJ activo salvo `PRJ_JVA`.

#### Scenario: Guardar prospecto sin dirección en un PRJ genérico
- **WHEN** el precompilador activo no es `PRJ_JVA` (por ejemplo `PRJ_ROVIEDO`, o cualquier otro) y el usuario deja vacío `FRAME_PROSPECTO_txtDireccion` al hacer clic en `FRAME_PROSPECTO_BGUARDAR`
- **THEN** el label del control muestra "Dirección" sin asterisco y el prospecto se guarda correctamente vía `setProspeccionMovilB_2`, sin mostrar el alert "Debe indicar la dirección del prospecto"

### Requirement: Dirección obligatoria para PRJ_JVA
El control `FRAME_PROSPECTO_txtDireccion` SHALL mostrar su label con asterisco ("Dirección*") y SHALL impedir guardar el prospecto con ese campo vacío cuando el precompilador activo es `PRJ_JVA`.

#### Scenario: Intentar guardar prospecto sin dirección en PRJ_JVA
- **WHEN** el precompilador activo es `PRJ_JVA` y el usuario deja vacío `FRAME_PROSPECTO_txtDireccion` al hacer clic en `FRAME_PROSPECTO_BGUARDAR`
- **THEN** el sistema muestra el alert "Debe indicar la dirección del prospecto" y no invoca `setProspeccionMovilB_2`

#### Scenario: Guardar prospecto con dirección cargada en PRJ_JVA
- **WHEN** el precompilador activo es `PRJ_JVA` y el usuario carga un valor en `FRAME_PROSPECTO_txtDireccion` antes de hacer clic en `FRAME_PROSPECTO_BGUARDAR`
- **THEN** el prospecto se guarda correctamente vía `setProspeccionMovilB_2`, enviando ese valor en el parámetro `DOMICILIO`
