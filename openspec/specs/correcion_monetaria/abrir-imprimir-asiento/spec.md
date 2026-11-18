# correcion_monetaria/abrir-imprimir-asiento Specification

## Purpose

Permite, desde el formulario `abm/correcion_monetaria`, ver e imprimir el asiento de ajuste por inflación
(R.E.I.) recién generado por `PROC_INDEXAR_MES`, con el mismo comportamiento que el Delphi
`TFormGenerarAsientosAjuste`.

## Requirements

### Requirement: Validación de campos antes de generar
Al presionar GENERAR (`CONTROL_FORM_10038878`), el formulario SHALL exigir que `ddlEmp`, `ddlEje` y
`txtFecDes` tengan valor antes de invocar el webservice `Insertar_Indexar_Mes`.

#### Scenario: Falta algún campo
- **WHEN** el usuario presiona GENERAR con `ddlEmp`, `ddlEje` o `txtFecDes` vacío
- **THEN** se muestra `BSAlert` indicando que complete todos los campos, no se invoca `Insertar_Indexar_Mes`
  y no se abre `MODALASIENTO`

### Requirement: Error al generar el asiento
Si `Insertar_Indexar_Mes` (`PROC_INDEXAR_MES` con `GRABA = 1`) devuelve `ERROR` no vacío, o la llamada al
webservice falla, el formulario SHALL mostrar el error con `BSAlert`, no abrir el modal y dejar IMPRIMIR
deshabilitado y `COD_ASIENTO_GENERADO` vacío. El formulario MUST NOT usar `alert()`.

#### Scenario: PROC_INDEXAR_MES devuelve ERROR
- **WHEN** el usuario presiona GENERAR y la primera fila de `Insertar_Indexar_Mes` trae `ERROR` distinto de vacío
- **THEN** se muestra ese `ERROR` con `BSAlert`, `MODALASIENTO` no se abre, `COD_ASIENTO_GENERADO` queda
  vacío e IMPRIMIR queda deshabilitado

#### Scenario: Falla la llamada al webservice
- **WHEN** la invocación a `Insertar_Indexar_Mes` ejecuta su callback de error
- **THEN** el error se muestra con `BSAlert` (no con `alert()`) y no se abre `MODALASIENTO`

#### Scenario: Respuesta sin asiento
- **WHEN** `Insertar_Indexar_Mes` devuelve un resultado vacío o sin `COD_ASIENTO`
- **THEN** se muestra un `BSAlert` indicando que no se generó el asiento, no se abre `MODALASIENTO` e
  IMPRIMIR queda deshabilitado

### Requirement: Apertura del asiento generado
Si `Insertar_Indexar_Mes` devuelve `ERROR` vacío y un `COD_ASIENTO`, el formulario SHALL guardar ese valor
en el hidden `COD_ASIENTO_GENERADO`, mostrar "Se generó el asiento de ajuste." con `BSAlert`, abrir el modal
`MODALASIENTO` con `abm/ingreso_asientos` en modo consulta (`estado=3`, `clave=<COD_ASIENTO>`, `modoabm=1`)
dentro de `Contenedor_Pagina`, y habilitar IMPRIMIR.

#### Scenario: Generación exitosa
- **WHEN** el usuario presiona GENERAR y `Insertar_Indexar_Mes` devuelve `ERROR` vacío y `COD_ASIENTO` = 1234
- **THEN** `COD_ASIENTO_GENERADO` vale 1234, se muestra "Se generó el asiento de ajuste.", se abre
  `MODALASIENTO` con el iframe apuntando a `/abm/ingreso_asientos?estado=3&clave=1234&modoabm=1` e
  IMPRIMIR queda habilitado

#### Scenario: El mensaje no menciona "anexo"
- **WHEN** la generación es exitosa
- **THEN** el mensaje de éxito no contiene la palabra "anexo"

### Requirement: Impresión del asiento generado
El botón IMPRIMIR SHALL estar deshabilitado mientras `COD_ASIENTO_GENERADO` esté vacío y, al presionarlo,
SHALL abrir el reporte `crAsientosContablesModulos` filtrado únicamente por el asiento guardado
(`PCOD_ASIENTO = COD_ASIENTO_GENERADO`, `COD_FILTRO` sin valor).

#### Scenario: IMPRIMIR al abrir el formulario
- **WHEN** el formulario se carga
- **THEN** IMPRIMIR está deshabilitado

#### Scenario: Imprimir el asiento generado
- **WHEN** `COD_ASIENTO_GENERADO` vale 1234 y el usuario presiona IMPRIMIR
- **THEN** se abre `crAsientosContablesModulos` mostrando solo el asiento 1234

### Requirement: Limpieza al cambiar los filtros
Al cambiar `ddlEmp`, `ddlEje` o `txtFecDes`, el formulario SHALL vaciar `COD_ASIENTO_GENERADO` y deshabilitar
IMPRIMIR.

#### Scenario: Cambio de empresa tras generar
- **WHEN** `COD_ASIENTO_GENERADO` tiene valor y el usuario cambia `ddlEmp`
- **THEN** `COD_ASIENTO_GENERADO` queda vacío e IMPRIMIR deshabilitado

#### Scenario: Cambio de ejercicio o fecha tras generar
- **WHEN** `COD_ASIENTO_GENERADO` tiene valor y el usuario cambia `ddlEje` o `txtFecDes`
- **THEN** `COD_ASIENTO_GENERADO` queda vacío e IMPRIMIR deshabilitado
