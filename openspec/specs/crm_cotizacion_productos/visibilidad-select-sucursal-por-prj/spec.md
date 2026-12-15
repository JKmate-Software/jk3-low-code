# visibilidad-select-sucursal-por-prj Specification

## Purpose

Define para qué proyectos (PRJ) el select ajax "Sucursal" (`selSucursal`) del formulario `abm/crm_cotizacion_productos` debe estar visible u oculto al cargar el formulario.

## Requirements

### Requirement: Sucursal visible solo para PRJ_ROVIEDO
El control `selSucursal` del formulario `abm/crm_cotizacion_productos` SHALL mostrarse (label e input) cuando el precompilador activo es `PRJ_ROVIEDO`, y SHALL permanecer oculto para cualquier otro precompilador activo.

#### Scenario: Cargar el formulario con PRJ_ROVIEDO activo
- **WHEN** el precompilador activo es `PRJ_ROVIEDO` y se ejecuta `inicializarValores()` al cargar `abm/crm_cotizacion_productos`
- **THEN** el control `selSucursal` (label e input) se muestra, con su filtro `PCOD_USUARIO` cargado como hasta ahora

#### Scenario: Cargar el formulario con un PRJ distinto de PRJ_ROVIEDO activo
- **WHEN** el precompilador activo no es `PRJ_ROVIEDO` (por ejemplo `PRJ_JVA`, o ningún PRJ) y se ejecuta `inicializarValores()` al cargar `abm/crm_cotizacion_productos`
- **THEN** el control `selSucursal` (label e input) queda oculto y no es visible para el usuario
