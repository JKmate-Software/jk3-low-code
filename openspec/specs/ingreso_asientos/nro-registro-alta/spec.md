# nro-registro-alta Specification

## Purpose

Define cómo se comporta el control "Nro registro" (`asiento`) de `abm/ingreso_asientos` en el alta y en la edición de un asiento. El `COD_ASIENTO` que muestra recién existe después de insertar la fila.

## Requirements

### Requirement: "Nro registro" no bloquea el alta de un asiento
El control "Nro registro" (`asiento`, `COD_PROCESO_SISTEMA_CONTROL` 100202288) SHALL estar configurado con `REQUERIDO = 0`. Un alta en `abm/ingreso_asientos` MUST poder guardarse con ese control vacío, porque el `COD_ASIENTO` lo asigna el trigger `CRE_ASIENTOS` al insertar en `ASIENTOS`.

#### Scenario: Alta de un asiento balanceado con "Nro registro" vacío
- **WHEN** el usuario crea un asiento nuevo, completa Ejercicio, Empresa, Código, Fecha y Concepto, carga en `GRILLA_DET_ASIENTOS` filas que balancean (`txtDiferencia` = 0) y guarda dejando vacío "Nro registro" (`asiento`)
- **THEN** la plataforma no muestra "Debe indicar un valor para Nro registro"
- **AND** se ejecuta `FORM_ONBEFOREINSERTRECORD` con sus validaciones (balanceo y `PROC_VALIDAR_FECHA_ASIENTO`)
- **AND** si esas validaciones pasan, se inserta el registro en `ASIENTOS` con un `COD_ASIENTO` asignado por `CRE_ASIENTOS`

#### Scenario: Los demás obligatorios se siguen validando
- **WHEN** el usuario intenta guardar un alta con Fecha (`fecha`) o Concepto (`concepto`) vacíos
- **THEN** la plataforma sigue bloqueando el guardado con el aviso de campo obligatorio de ese control

### Requirement: "Nro registro" muestra el COD_ASIENTO en la edición
Al abrir un asiento existente, `FORM_ONLOADRECORD` SHALL seguir cargando en el control `asiento` el `COD_ASIENTO` del registro, y la modificación MUST poder guardarse sin que "Nro registro" la bloquee.

#### Scenario: Edición de un asiento existente
- **WHEN** el usuario abre un asiento existente desde la búsqueda
- **THEN** "Nro registro" (`asiento`) muestra el `COD_ASIENTO` de ese registro
- **AND** al guardar la modificación no aparece "Debe indicar un valor para Nro registro"

### Requirement: El alta abre sin errores de JS por filas vacías de la grilla
`completarGrillaDetAsientos()` SHALL ignorar las entradas `undefined` de `FuncionesGrillas.data("GRILLA_DET_ASIENTOS").filas`, tanto al completar `LEYENDA`/descripciones como al calcular los totales Debe/Haber.

#### Scenario: Apertura del formulario en modo alta
- **WHEN** el usuario abre `abm/ingreso_asientos` para cargar un asiento nuevo
- **THEN** la página no lanza `Cannot set properties of undefined (setting 'LEYENDA')`
- **AND** las filas reales que se carguen después se siguen completando como antes

### Requirement: Una validación fallida no borra la descripción de las cuentas
Si `FORM_ONBEFOREINSERTRECORD` o `FORM_ONBEFOREUPDATERECORD` devuelven `false`, las filas de `GRILLA_DET_ASIENTOS` SHALL conservar `CUENTA`; la limpieza de `ELIMINAR`/`CUENTA` MUST hacerse solo cuando el guardado continúa.

#### Scenario: Guardado cortado por una validación
- **WHEN** el usuario guarda un asiento (alta o modificación) y una validación lo corta (desbalanceado o fecha inválida)
- **THEN** la columna "Cuentas" sigue mostrando la descripción de cada cuenta, no `undefined`
- **AND** al corregir y guardar, el asiento se graba igual que antes
