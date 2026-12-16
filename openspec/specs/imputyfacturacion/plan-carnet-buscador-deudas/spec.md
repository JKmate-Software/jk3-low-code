# plan-carnet-buscador-deudas Specification

## Purpose

Que en el buscador de deudas de Imputación y Facturación (`abm/imputyfacturacion`, browser `getDeudasXClie`) se
pueda distinguir de qué plan es cada carnet de servicios sociales cuando un cliente tiene más de uno.

## Requirements

### Requirement: Plan del carnet en "Descripción contrato"
En las filas de `TABLA = 'CUOTAS_PERIODICAS'`, `PROC_GET_DEUDAS_X_CLIE` SHALL devolver en `DESCRIPCION_CONTRATO` las
descripciones (`PLAN_SERVICIOS_SOCIALES.DESCRIPCION`, sin espacios a los costados) de los planes distintos de los
integrantes vigentes del carnet: filas de `CONFIG_CUOTA_PER_CLIENTES` de esa `COD_CONFIGURACION` con
`COD_PLAN_SERVICIO` no nulo y `FECHA_SALIDA` nula o posterior a la fecha actual. Los planes van separados por `', '`
y el valor se recorta a 50 caracteres. Vale igual para las tres formas de búsqueda: por `COD_CONFIGURACION`, por
`COD_CLIENTE` y por `COD_PROPUESTA`.

#### Scenario: Cliente con un carnet de cada plan
- **WHEN** en la base de OMSA se busca la deuda del cliente 17316, que tiene el carnet 13483 (integrantes con PLAN
  COMUNIDAD) y el 13498 (integrantes con PLAN OMSA)
- **THEN** el browser `getDeudasXClie` muestra "PLAN COMUNIDAD" en "Descripción contrato" del legajo 13483 y "PLAN
  OMSA" en el del 13498, y "Descripcion" sigue mostrando "PLANTILLA SERV SOC" en los dos

#### Scenario: Carnet con integrantes de planes distintos
- **WHEN** los integrantes vigentes de un carnet tienen dos planes distintos
- **THEN** "Descripción contrato" muestra los dos planes separados por coma, sin repetir ninguno

#### Scenario: Integrante dado de baja
- **WHEN** un integrante del carnet tiene `FECHA_SALIDA` igual o anterior a la fecha actual
- **THEN** su plan no aparece en "Descripción contrato", salvo que otro integrante vigente tenga el mismo plan

#### Scenario: Lista de planes de más de 50 caracteres
- **WHEN** la lista de planes del carnet supera los 50 caracteres
- **THEN** "Descripción contrato" muestra los primeros 50 caracteres y el browser abre sin error

### Requirement: Carnets sin plan conservan la descripción
Cuando una fila de `TABLA = 'CUOTAS_PERIODICAS'` no tiene integrantes vigentes con plan, `PROC_GET_DEUDAS_X_CLIE`
SHALL devolver en `DESCRIPCION_CONTRATO` el valor de `CONFIG_CUOTAS_PERIODICAS.DESCRIPCION`, como hasta ahora. Las
filas de `TABLA = 'CUOTAS'` y `TABLA = 'DOCUMENTOS_FONDOS'`, el resto de las columnas, el orden de las filas y qué
configuraciones entran (incluidos los estados de la macro `ESTREACORI`) no cambian.

#### Scenario: Cuota periódica sin integrantes con plan
- **WHEN** se busca un carnet sin filas en `CONFIG_CUOTA_PER_CLIENTES` con `COD_PLAN_SERVICIO`, o con todos sus
  integrantes dados de baja
- **THEN** "Descripción contrato" muestra lo mismo que "Descripcion"

#### Scenario: Créditos y documentos de fondos
- **WHEN** se busca la deuda de un cliente con créditos (`CUOTAS`) o documentos de fondos (`DOCUMENTOS_FONDOS`)
- **THEN** esas filas devuelven la misma `DESCRIPCION_CONTRATO` que antes del cambio

#### Scenario: Selección de una deuda
- **WHEN** el operador selecciona un legajo en `getDeudasXClie` y confirma con "Seleccionar registro"
- **THEN** `Continuar` carga las cuotas en `GRILLACUOTAS` igual que antes del cambio, porque solo usa
  `COD_CONFIGURACION_SALIDA` y `TABLA`
