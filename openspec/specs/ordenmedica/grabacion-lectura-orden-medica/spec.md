# ordenmedica/grabacion-lectura-orden-medica Specification

## Purpose

Define qué datos recibe y devuelve el ABM Orden Médica (`1000010195-ordenmedica`) al grabar y leer la
cabecera y los renglones de una orden, sin romper a los formularios y reportes que ya usan esos
webservices.

## Requirements

### Requirement: Grabación de cabecera con los datos externos
El webservice `setInsertaOrdenMed` SHALL aceptar los parámetros opcionales `COD_OBRA_SOCIAL`,
`COD_PLAN_OBRA_SOCIAL`, `COD_MATRICULA_MEDICO`, `NRO_AFILIADO`, `DIAGNOSTICO`, `COD_DIAGNOSTICO`,
`INDICACIONES` y `CONFIDENCIAL`, grabarlos en `ORDENES_MEDICAS` y seguir devolviendo
`COD_ORDEN_MEDICA`. Si `CONFIDENCIAL` no llega, SHALL grabarse en 0.

#### Scenario: Cabecera con los parámetros nuevos
- **WHEN** se llama a `setInsertaOrdenMed` con los parámetros actuales más `COD_OBRA_SOCIAL`, `COD_PLAN_OBRA_SOCIAL`, `COD_MATRICULA_MEDICO`, `NRO_AFILIADO`, `DIAGNOSTICO` de 200 caracteres, `COD_DIAGNOSTICO`, `INDICACIONES` y `CONFIDENCIAL = 1`
- **THEN** devuelve `COD_ORDEN_MEDICA`, y la fila de `ORDENES_MEDICAS` con ese código tiene esos 8 valores

#### Scenario: Llamada sin los parámetros nuevos
- **WHEN** se llama a `setInsertaOrdenMed` solo con los parámetros que envían hoy `abm/ordenmedica` y `abm/teleconsulta`
- **THEN** la orden se graba igual que antes, devuelve `COD_ORDEN_MEDICA`, deja en NULL los 7 campos nuevos de datos y graba `CONFIDENCIAL` en 0

### Requirement: Lectura de cabecera con los datos externos
El webservice `getOrdenMedica` SHALL devolver, además de `COD_ORDEN_MEDICA`, `COD_TIPO_ORDEN_MEDICA`,
`FECHA` y `OBSERVACIONES`, los campos `COD_OBRA_SOCIAL`, `COD_PLAN_OBRA_SOCIAL`,
`COD_MATRICULA_MEDICO`, `NRO_AFILIADO`, `DIAGNOSTICO`, `COD_DIAGNOSTICO`, `INDICACIONES` y
`CONFIDENCIAL` de la orden pedida en `PCOD_ORDEN_MEDICA`. `CONFIDENCIAL` SHALL devolverse en 0 cuando
esté en NULL.

#### Scenario: Abrir una orden grabada con los datos nuevos
- **WHEN** se llama a `getOrdenMedica` con el `PCOD_ORDEN_MEDICA` de una orden grabada con los 8 campos
- **THEN** devuelve una fila con los 8 valores tal como se grabaron, además de los campos que devolvía antes

### Requirement: Grabación de renglón con práctica externa, diagnóstico y cantidad
El webservice `setInsertaDetOrMed` SHALL aceptar los parámetros opcionales `COD_PRACTICA`,
`COD_DIAGNOSTICO` y `CANTIDAD`, grabarlos en `DET_ORDENES_MEDICAS`, y aceptar `PRACTICA` y
`DIAGNOSTICO` de hasta 200 caracteres. `COD_ARTICULO` SHALL grabarse con el valor recibido, y quedar
en NULL si no llega o llega en -1.

#### Scenario: Renglón del ABM con práctica externa
- **WHEN** `abm/ordenmedica` llama a `setInsertaDetOrMed` con `COD_ORDEN_MEDICA`, `COD_PRACTICA`, `PRACTICA` de 150 caracteres, `COD_DIAGNOSTICO`, `DIAGNOSTICO`, `CANTIDAD` y `OBSERVACIONES`, sin `COD_ARTICULO`
- **THEN** se agrega en `DET_ORDENES_MEDICAS` un renglón con el siguiente `ORDEN`, esos valores completos y `COD_ARTICULO` en NULL

#### Scenario: Renglón de teleconsulta sin los parámetros nuevos
- **WHEN** `abm/teleconsulta` llama a `setInsertaDetOrMed` con `COD_ORDEN_MEDICA`, `COD_ARTICULO`, `PRACTICA`, `DIAGNOSTICO`, `OBSERVACIONES` y `COD_CODIGO_CIE`, como hoy
- **THEN** el renglón se graba igual que antes, con su `COD_ARTICULO`, y `COD_PRACTICA`, `COD_DIAGNOSTICO` y `CANTIDAD` en NULL

### Requirement: Lectura de renglones para la grilla
El webservice `getDetOrdenesMed` SHALL devolver, por cada renglón de la orden pedida en
`PCOD_ORDEN_MEDICA`, `COD_ORDEN_MEDICA`, `ORDEN`, `EXAMEN`, `PRACTICA` (mismo valor que `EXAMEN`),
`COD_PRACTICA`, `DIAGNOSTICO`, `COD_DIAGNOSTICO`, `CANTIDAD`, `OBSERVACIONES` y `COD_CODIGO_CIE`, con
`PRACTICA`, `EXAMEN` y `DIAGNOSTICO` de hasta 200 caracteres sin truncar.

#### Scenario: Grilla con los campos nuevos
- **WHEN** se llama a `getDetOrdenesMed` para una orden con un renglón grabado con `COD_PRACTICA`, `PRACTICA` de 150 caracteres, `COD_DIAGNOSTICO` y `CANTIDAD`
- **THEN** devuelve ese renglón con todos los campos listados y el texto de `PRACTICA` y `EXAMEN` completo

#### Scenario: Grilla actual sin cambios de pantalla
- **WHEN** `GRILLADETALLES` de `1000010195-ordenmedica` se llena con `getDetOrdenesMed`, que sigue usando las columnas `EXAMEN` y `DIAGNOSTICO`
- **THEN** muestra los renglones igual que antes del cambio

### Requirement: Compatibilidad con los otros consumidores de la lectura de órdenes
`PROC_GET_ORDENES_MEDICAS` SHALL seguir devolviendo las mismas salidas, en el mismo orden y con el
mismo contenido, para `getOrdenesMed` (`abm/doc_hcl_ambulatoria`, `abm/miagendamenu`,
`abm/teleconsulta`, reporte `SR_OrdenEstudio`) y `getReporteOrdMed` (reportes
`Solicitud de Examenes` y `solicitudExamenes`). Las salidas nuevas SHALL agregarse al final, y
`EXAMEN` y `DIAGNOSTICO` SHALL admitir 200 caracteres sin error de truncamiento.

#### Scenario: Texto largo en una orden leída por otro consumidor
- **WHEN** una orden tiene un renglón con `PRACTICA` de 150 caracteres y se consulta con `getOrdenesMed` o `getReporteOrdMed`
- **THEN** la consulta devuelve el renglón con el texto completo, sin error de string truncation

#### Scenario: Eliminar renglones y órdenes sigue igual
- **WHEN** después del cambio se llama a `setEliminaDetOrMed` o `setEliminarOrdenMedica` como hoy
- **THEN** eliminan el renglón o la orden igual que antes
