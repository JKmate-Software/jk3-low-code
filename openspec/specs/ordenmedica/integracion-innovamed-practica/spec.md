# ordenmedica/integracion-innovamed-practica Specification

## Purpose

Define qué datos de una orden médica (`ORDENES_MEDICAS` / `DET_ORDENES_MEDICAS`) entregan
`PROC_GET_PRACTICA_INNOVAMED` y `PROC_GET_DET_PRACTICA_INNOVAMED` a la integración que prescribe
prácticas en Innovamed.

## Requirements

### Requirement: Cabecera de la práctica desde la orden real
`PROC_GET_PRACTICA_INNOVAMED(P_COD_PRACTICA_MEDICA)` SHALL tratar `P_COD_PRACTICA_MEDICA` como
`ORDENES_MEDICAS.COD_ORDEN_MEDICA` y devolver exactamente una fila con los datos de esa orden, con
estas fuentes:
- **Paciente**: `CLIENTES` por `COD_CLIENTE`. El tipo de documento se traduce igual que en
  `PROC_GET_RECETA_INNOVAMED`. `PACIENTE_CUIL` sale de `CUIT`. Localidad, provincia, país y
  `PAC_DOM_*` salen de `DOMICILIO_COMPLETO_TODOS_PARAM(CLIENTES.COD_DOMICILIO)`.
- **Médico**: `PROVEEDORES` por `COD_PROVEEDOR`. `MEDICO_ID_TRIBUTARIO` sale de `CUIT` y
  `FIRMA_LINK` de `FIRMA_DIGITAL`.
- **Matrícula**: `MATRICULAS_MEDICOS` por `ORDENES_MEDICAS.COD_MATRICULA_MEDICO`:
  - `MATRICULA_TIPO` sale de `TIPOS_MATRICULAS_MEDICOS.CODIGO`;
  - `MATRICULA_PROVINCIA` de `PROVINCIAS`;
  - `MATRICULA_PROFESION` de `PROFESIONES.PROFESION`;
  - `MATRICULA_ESPECIALIDAD` de `SUBCATEGORIAS_PROVEEDORES.DESCRIPCION`;
  - `SELLO_LINEA1/2/3` se arman como en receta.
- **Clínica**: `DIAGNOSTICO`, `INDICACIONES` y `OBSERVACIONES` de `ORDENES_MEDICAS`.
- **Lugar de atención**: `LUG_DOM_*` salen del domicilio del médico (`PROVEEDORES.COD_DOMICILIO`).
  `LUGAR_DATOS_CONTACTO` y `LUGAR_EMAIL` salen del teléfono y el email del médico.
- **Subemisor**: proveedor `ORDENES_MEDICAS.COD_SANATORIO`, con su razón social, CUIT y dirección.
- **Fijos**:
  - `CLIENTE_APP_ID = 498`;
  - `IMPRIMIR_DIAGNOSTICO = 'S'`;
  - `POSTDATADAS_CANTIDAD = 0`, `POSTDATADAS_DIAS = 0`;
  - en NULL: `FECHA_EMISION`, `LUGAR_NOMBRE_CONSULTORIO`, `LUGAR_LOGO`, `MEDICO_ID_REFEPS`,
    `SUBEMISOR_LOGO_LINK`, `EXTRA_SINIESTRO`, `EXTRA_PRESTADOR`.

La firma (1 parámetro de entrada, 76 de salida, mismos nombres y tipos) SHALL quedar igual. Los textos
más largos que el parámetro de salida SHALL recortarse en vez de provocar un error de truncamiento.

#### Scenario: Orden completa
- **WHEN** se ejecuta `SELECT * FROM PROC_GET_PRACTICA_INNOVAMED(<COD_ORDEN_MEDICA>)` para una orden con paciente, médico, matrícula, sanatorio y obra social
- **THEN** devuelve 1 fila con el apellido y el documento del paciente de `CLIENTES`, el médico de `PROVEEDORES`, la matrícula de `MATRICULAS_MEDICOS`, `DIAGNOSTICO` e `INDICACIONES` de la orden, `CLIENTE_APP_ID = 498` e `IMPRIMIR_DIAGNOSTICO = 'S'`, y ningún valor del ejemplo fijo ("Tissera", "Castro", "43243")

#### Scenario: Orden inexistente
- **WHEN** se ejecuta `PROC_GET_PRACTICA_INNOVAMED` con un código que no existe en `ORDENES_MEDICAS`
- **THEN** devuelve 0 filas, sin error

#### Scenario: Lugar de atención
- **WHEN** el médico de la orden tiene `PROVEEDORES.COD_DOMICILIO`
- **THEN** `LUG_DOM_CALLE`, `LUG_DOM_NUMERO`, `LUG_DOM_LOCALIDAD`, `LUG_DOM_PROVINCIA` y `LUG_DOM_DIRECCION` salen de ese domicilio, y `LUGAR_NOMBRE_CONSULTORIO` es NULL

### Requirement: Cobertura de la orden
La cobertura SHALL salir de la obra social y el plan de la orden (`ORDENES_MEDICAS.COD_OBRA_SOCIAL`,
`COD_PLAN_OBRA_SOCIAL`):
- `COBERTURA_ID_FINANCIADOR` = `ENTIDADES.CODIGO` de la obra social;
- `COBERTURA_PLAN` / `COBERTURA_PLAN_ID` salen de `PLANES_OBRAS_SOCIALES`;
- `COBERTURA_NUMERO` = `ORDENES_MEDICAS.NRO_AFILIADO`;
- `COBERTURA_DNI_TITULAR` = documento del paciente.

Si la orden no tiene obra social, todos los `COBERTURA_*` SHALL ser NULL. Que el paciente tenga varias
filas en `CLIENTES_OBRAS_SOCIALES` no SHALL provocar error.

#### Scenario: Orden sin obra social
- **WHEN** la orden tiene `COD_OBRA_SOCIAL` NULL
- **THEN** `PROC_GET_PRACTICA_INNOVAMED` devuelve la fila con `COBERTURA_ID_FINANCIADOR` NULL y sin error

#### Scenario: Paciente con la obra social repetida
- **WHEN** el paciente tiene dos filas en `CLIENTES_OBRAS_SOCIALES` para la obra social de la orden
- **THEN** `PROC_GET_PRACTICA_INNOVAMED` devuelve 1 fila, sin error "multiple rows in singleton select"

### Requirement: Renglones de la práctica
`PROC_GET_DET_PRACTICA_INNOVAMED(P_COD_PRACTICA_MEDICA)` SHALL devolver una fila por renglón de
`DET_ORDENES_MEDICAS` de esa orden con `COD_PRACTICA` no NULL, ordenadas por `ORDEN`:
- `ID_PRACTICA` = `COD_PRACTICA`;
- `NOMBRE` = `PRACTICA`;
- `CANTIDAD` = `CANTIDAD`;
- `DIAGNOSTICO` = `DIAGNOSTICO` del renglón;
- `CODIGO_DIAGNOSTICO` = `CODIGOS_CIES_10.CODIGO` por `COD_DIAGNOSTICO`;
- `OBSERVACIONES` = `OBSERVACIONES`;
- `CODIGO` y `CATEGORIA` en NULL.

Los renglones sin `COD_PRACTICA` (cargados antes del ABM nuevo) SHALL excluirse. La firma SHALL quedar
igual.

#### Scenario: Orden con dos prácticas
- **WHEN** la orden tiene dos renglones con `COD_PRACTICA` 117 (cantidad 2) y 101 (cantidad 1)
- **THEN** `PROC_GET_DET_PRACTICA_INNOVAMED` devuelve 2 filas con `ID_PRACTICA` 117 y 101, sus `CANTIDAD` y el `CODIGO_DIAGNOSTICO` CIE-10 de cada renglón

#### Scenario: Renglón viejo sin práctica de Innovamed
- **WHEN** la orden tiene un renglón con `COD_PRACTICA` NULL y otro con `COD_PRACTICA` 117
- **THEN** `PROC_GET_DET_PRACTICA_INNOVAMED` devuelve solo la fila de la práctica 117
