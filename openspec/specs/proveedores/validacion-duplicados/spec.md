# validacion-duplicados Specification

## Purpose

Define cuándo el ABM de Proveedores rechaza un alta o modificación por documento o CUIT/RFC
repetido, y qué RFC genéricos quedan exceptuados de esa unicidad.

## Requirements

### Requirement: RFC genéricos pueden repetirse
Al validar un alta o modificación de proveedor sin tipo y número de documento cargados,
`PROC_VALIDAR_INSERT_PROVEEDORES` SHALL devolver `VALIDO = 1` cuando el CUIT/RFC es uno de los RFC
genéricos `XAXX010101000` (genérico nacional) o `XEXX010101000` (genérico para residentes en el
extranjero), aunque otro proveedor ya tenga ese mismo valor en `PROVEEDORES.CUIT`.

#### Scenario: Alta de un segundo proveedor con RFC genérico extranjero
- **GIVEN** existe un proveedor con `CUIT = 'XEXX010101000'`
- **WHEN** en `abm/proveedores` se graba un proveedor nuevo con RFC `XEXX010101000` con `ES_PERSONA` sin marcar (el formulario envía solo el CUIT/RFC), y `FORM_ONBEFOREINSERTRECORD` llama a `PROC_VALIDAR_INSERT_PROVEEDORES`
- **THEN** el SP devuelve `VALIDO = 1` y el proveedor se graba sin el aviso "Ya existe un proveedor con el mismo NIT o nro de documento"

#### Scenario: Modificación de un proveedor con RFC genérico extranjero
- **GIVEN** existen dos proveedores distintos y uno de ellos ya tiene `CUIT = 'XEXX010101000'`
- **WHEN** se modifica el otro cargándole RFC `XEXX010101000`, y `FORM_ONBEFOREUPDATERECORD` llama a `PROC_VALIDAR_INSERT_PROVEEDORES`
- **THEN** el SP devuelve `VALIDO = 1` y la modificación se graba sin aviso de duplicado

#### Scenario: RFC genérico nacional se sigue pudiendo repetir
- **GIVEN** existe un proveedor con `CUIT = 'XAXX010101000'`
- **WHEN** se graba otro proveedor con RFC `XAXX010101000` con `ES_PERSONA` sin marcar (el formulario envía solo el CUIT/RFC)
- **THEN** `PROC_VALIDAR_INSERT_PROVEEDORES` devuelve `VALIDO = 1`

### Requirement: Otros CUIT/RFC repetidos se rechazan
Para cualquier CUIT/RFC no vacío distinto de los RFC genéricos, sin tipo y número de documento
cargados, `PROC_VALIDAR_INSERT_PROVEEDORES` SHALL devolver `VALIDO = 0` si otro proveedor (distinto
`COD_PROVEEDOR`) tiene el mismo `CUIT`, y el formulario SHALL seguir mostrando el mensaje actual de
duplicado.

#### Scenario: RFC repetido no genérico
- **GIVEN** existe un proveedor con `CUIT = 'AAA010101AAA'`
- **WHEN** se graba otro proveedor con RFC `AAA010101AAA` con `ES_PERSONA` sin marcar (el formulario envía solo el CUIT/RFC)
- **THEN** `PROC_VALIDAR_INSERT_PROVEEDORES` devuelve `VALIDO = 0` y el formulario muestra "Ya existe un proveedor con el mismo NIT o nro de documento"

#### Scenario: El mismo proveedor conserva su RFC
- **GIVEN** un proveedor con `CUIT = 'AAA010101AAA'` y ningún otro con ese valor
- **WHEN** se modifica ese mismo proveedor sin cambiar el RFC
- **THEN** `PROC_VALIDAR_INSERT_PROVEEDORES` devuelve `VALIDO = 1`
