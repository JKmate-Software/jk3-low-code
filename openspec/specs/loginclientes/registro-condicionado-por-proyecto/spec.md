# registro-condicionado-por-proyecto Specification

## Purpose

Controla la visibilidad del botón "Registrarse" del formulario `abm/loginclientes` según los
precompiladores de proyecto activos en la instancia, para instancias donde el autoregistro de
clientes no debe estar disponible.

## Requirements

### Requirement: Ocultar "Registrarse" cuando existe PRJ_COL_CAM_PAZ

El formulario `abm/loginclientes` SHALL ocultar el botón "Registrarse" (`REGISTRARSE`,
`COD_PROCESO_SISTEMA_CONTROL` 100013482) al cargarse cuando el precompilador `PRJ_COL_CAM_PAZ` está
activo en la instancia.

#### Scenario: Instancia con PRJ_COL_CAM_PAZ activo
- **WHEN** se carga `abm/loginclientes` (evento `FORM_ONLOAD`) y `existePrecompilador("PRJ_COL_CAM_PAZ")` devuelve verdadero
- **THEN** el botón `REGISTRARSE` queda oculto y no es interactuable

#### Scenario: Instancia sin PRJ_COL_CAM_PAZ
- **WHEN** se carga `abm/loginclientes` (evento `FORM_ONLOAD`) y `existePrecompilador("PRJ_COL_CAM_PAZ")` devuelve falso
- **THEN** el botón `REGISTRARSE` se muestra normalmente, con su comportamiento actual (click dispara `REGISTRARSE_CLICK`, que redirige a `/abm/autog_crear_cliente`)
