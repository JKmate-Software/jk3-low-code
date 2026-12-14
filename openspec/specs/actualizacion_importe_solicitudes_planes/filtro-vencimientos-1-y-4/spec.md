# filtro-vencimientos-1-y-4 Specification

## Purpose

Permitir que en `abm/actualizacionImporteSolicitudesPlanes` se carguen en una sola corrida las configuraciones de
los tipos de vencimiento 1 y 4, los que la renovación masiva de Plenitud renueva, sin cargar los demás tipos.

## Requirements

### Requirement: Opción "Vencimientos 1 y 4" en el filtro de tipo de vencimiento
El control `selectTiposVencimientos` SHALL tomar sus opciones de `PROC_GET_TIPOS_VENC_ACT_IMP`. Con el
precompilador `PRJ_PLENITUD` activo, la primera opción MUST ser "Vencimientos 1 y 4" con `COD_TIPO_VENCIMIENTO`
= `-14` (valor que representa los tipos 1 y 4), seguida de todos los registros de `TIPOS_VENCIMIENTOS` con su código
y descripción, ordenados por descripción. Sin `PRJ_PLENITUD`, MUST ofrecer solo los registros de
`TIPOS_VENCIMIENTOS`. El control MUST seguir siendo de selección simple.

#### Scenario: Plenitud ve la opción combinada primero
- **WHEN** con `PRJ_PLENITUD` activo el usuario abre `selectTiposVencimientos`
- **THEN** la primera opción es "Vencimientos 1 y 4" y después aparecen todos los tipos de `TIPOS_VENCIMIENTOS`
  ("Vencimiento 0", "Vencimiento 1", ..., "Vencimiento 5" en plenitud-test)

#### Scenario: Otra instalación no ve la opción combinada
- **WHEN** sin `PRJ_PLENITUD` el usuario abre `selectTiposVencimientos`
- **THEN** aparecen solo los tipos de `TIPOS_VENCIMIENTOS`, igual que antes de este cambio

#### Scenario: Otros formularios no cambian
- **WHEN** se abre cualquier otro formulario que usa `PROC_GET_TIPOS_VENCIMIENTOS` (por ejemplo
  `abm/contratosserviciossociales`)
- **THEN** su lista de tipos de vencimiento no incluye "Vencimientos 1 y 4"

### Requirement: Carga de la tabla temporal con los tipos 1 y 4
Cuando `LLENAR_TABLA_TEMP_VAR_SS_JK3` recibe `COD_TIPO_VENCIMIENTO` = `-14`, SHALL cargar solo las configuraciones
cuyo contrato (`CONFIG_CUOTAS_PERIODICAS.COD_CONTRATO_SS` → `CONTRATOS_SS.COD_TIPO_VENCIMIENTO`) tenga tipo de
vencimiento 1 o 4, aplicando los demás filtros (rango de configuraciones, categoría, zona de cobranza, contrato, plan,
fecha de aniversario, importación CSV) igual que con un tipo puntual. Las configuraciones sin contrato o con contrato
sin tipo de vencimiento MUST NOT entrar. Con cualquier otro valor de `COD_TIPO_VENCIMIENTO`, incluido vacío, el
resultado MUST ser el mismo que antes de este cambio.

#### Scenario: Corrida con "Vencimientos 1 y 4"
- **WHEN** con `PRJ_PLENITUD` el usuario elige "Vencimientos 1 y 4" en `selectTiposVencimientos`, completa el rango
  `codConfigDesde`/`codConfigHasta` y presiona `btnActualizarConFiltros`
- **THEN** `GRILLA_DATOS_PLANES` muestra las configuraciones activas del rango cuyo contrato es de tipo 1 o 4, y la
  cantidad es la suma de lo que se obtiene eligiendo "Vencimiento 1" y "Vencimiento 4" por separado con los mismos
  filtros

#### Scenario: Configuraciones sin contrato
- **WHEN** en el rango hay configuraciones sin `COD_CONTRATO_SS` y el usuario elige "Vencimientos 1 y 4"
- **THEN** esas configuraciones no aparecen en `GRILLA_DATOS_PLANES`

#### Scenario: Combinado con otros filtros
- **WHEN** el usuario elige "Vencimientos 1 y 4" junto con un plan en `selectPlanes` (o una fecha en
  `dateAniversario`, o un CSV importado)
- **THEN** se cargan solo las configuraciones de tipo 1 o 4 que además cumplen ese filtro

#### Scenario: Un tipo puntual sigue igual
- **WHEN** el usuario elige un tipo puntual (por ejemplo "Vencimiento 2") o deja el filtro vacío con un contrato
  elegido
- **THEN** la carga es la misma que antes de este cambio

#### Scenario: La renovación sigue igual
- **WHEN** después de cargar con "Vencimientos 1 y 4" el usuario presiona `btnGrabarRenovacion`
- **THEN** `PROC_LIST_CONFIG_RENOV_INCOMP` y `PROC_GRABAR_ACTPREMAS_SS` se ejecutan como antes, sobre las
  configuraciones cargadas
