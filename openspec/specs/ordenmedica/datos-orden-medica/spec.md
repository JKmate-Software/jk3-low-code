# ordenmedica/datos-orden-medica Specification

## Purpose

Define qué datos de una orden médica (cabecera y prácticas del detalle) puede guardar la base para el
ABM Orden Médica rearmado sobre funciones externas, y cómo se preservan las órdenes existentes.

## Requirements

### Requirement: Cabecera con datos de obra social, médico, diagnóstico e indicaciones
La tabla `ORDENES_MEDICAS` SHALL tener las columnas `COD_OBRA_SOCIAL INTEGER`,
`COD_PLAN_OBRA_SOCIAL INTEGER`, `COD_MATRICULA_MEDICO INTEGER`, `NRO_AFILIADO VARCHAR(50)`,
`DIAGNOSTICO VARCHAR(200)`, `COD_DIAGNOSTICO INTEGER`, `INDICACIONES VARCHAR(200)` y
`CONFIDENCIAL T_BOOLEAN`, todas nullable y sin FK hacia tablas locales.

#### Scenario: Columnas nuevas presentes en la cabecera
- **WHEN** se consulta `RDB$RELATION_FIELDS` para `ORDENES_MEDICAS`
- **THEN** aparecen las 8 columnas con el tipo o dominio indicado y `RDB$NULL_FLAG` nulo

#### Scenario: Orden nueva con los datos externos
- **WHEN** se inserta una fila en `ORDENES_MEDICAS` con `COD_OBRA_SOCIAL`, `COD_PLAN_OBRA_SOCIAL`, `COD_MATRICULA_MEDICO`, `NRO_AFILIADO`, `DIAGNOSTICO` de 200 caracteres, `COD_DIAGNOSTICO`, `INDICACIONES` y `CONFIDENCIAL = 1`
- **THEN** la fila se graba y esos valores se leen igual

#### Scenario: CONFIDENCIAL solo admite 0 o 1
- **WHEN** se intenta grabar `ORDENES_MEDICAS.CONFIDENCIAL = 2`
- **THEN** Firebird rechaza la sentencia por el `CHECK (VALUE IN (0,1))` del dominio `T_BOOLEAN`

### Requirement: Detalle con práctica externa, diagnóstico y cantidad
La tabla `DET_ORDENES_MEDICAS` SHALL tener las columnas nullable `COD_PRACTICA INTEGER` (el id que
devuelve `innovamedPracticas`, sin FK), `COD_DIAGNOSTICO INTEGER` y `CANTIDAD INTEGER`, y sus
columnas `PRACTICA` y `DIAGNOSTICO` SHALL ser `VARCHAR(200)`.

#### Scenario: Columnas nuevas y ampliadas en el detalle
- **WHEN** se consulta `RDB$RELATION_FIELDS`/`RDB$FIELDS` para `DET_ORDENES_MEDICAS`
- **THEN** existen `COD_PRACTICA`, `COD_DIAGNOSTICO` y `CANTIDAD` como `INTEGER` nullable, y `PRACTICA` y `DIAGNOSTICO` tienen `RDB$CHARACTER_LENGTH = 200`

#### Scenario: Práctica externa sin relación local
- **WHEN** se graba un detalle con un `COD_PRACTICA` que no existe en `CODIGOS_CIES_10` ni en ninguna otra tabla local
- **THEN** la fila se graba sin error de integridad referencial

#### Scenario: Texto de práctica de más de 100 caracteres
- **WHEN** se graba `DET_ORDENES_MEDICAS.PRACTICA` con un texto de 150 caracteres
- **THEN** se guarda completo, sin error de truncamiento

### Requirement: Compatibilidad con las órdenes existentes
El cambio de esquema SHALL conservar todas las filas y valores existentes de `ORDENES_MEDICAS` y
`DET_ORDENES_MEDICAS`, incluidas las columnas que la nueva versión no usa (`COD_COBERTURA_MEDICA`,
`COD_SEGURO`, `COD_ARTICULO`, `COD_CODIGO_CIE`), y el ABM `1000010195-ordenmedica` SHALL seguir
abriendo y grabando las órdenes como antes del cambio.

#### Scenario: Datos previos intactos
- **WHEN** se compara la cantidad de filas y los valores de `PRACTICA`/`DIAGNOSTICO` de `DET_ORDENES_MEDICAS` antes y después del script
- **THEN** son iguales, y las columnas nuevas quedan en NULL en las filas existentes

#### Scenario: Orden existente se abre y graba igual
- **WHEN** después del script se abre una orden existente en `1000010195-ordenmedica` y se graba sin cambios
- **THEN** el formulario la muestra y la graba igual que antes, sin errores
