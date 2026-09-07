# tipo-cuenta-bancaria-empleado Specification

## Purpose

Permitir registrar y validar el tipo de cuenta bancaria (`TIPO_CUENTA`) del empleado durante la
importación masiva de usuarios/empleados/vendedores desde Excel, contra el dominio Firebird
`T_TIPO_CUENTA_BANCO`.

## Requirements

### Requirement: Alta de tipo de cuenta bancaria en la carga de Excel
El evento `btnCargarArchivo_CLICK` del formulario `abm/importar_usuarios_empleados_vendedores`
SHALL leer la columna `TIPO_CUENTA` de cada fila del Excel y enviarla como parámetro
`TIPO_CUENTA_ENTRA` al invocar el webservice `PROC_INS_SEMI_USR_EMP_VEND`, guardándose en
`SEMI_USR_EMP_VEND.TIPO_CUENTA`. El campo es opcional: una fila sin ese dato SHALL persistirse con
`TIPO_CUENTA` en `NULL`.

#### Scenario: Fila del Excel con tipo de cuenta informado
- **WHEN** se carga un Excel cuya fila tiene la columna `TIPO_CUENTA` con un valor de texto
- **THEN** `PROC_INS_SEMI_USR_EMP_VEND` inserta esa fila en `SEMI_USR_EMP_VEND` con `TIPO_CUENTA`
  igual a ese valor

#### Scenario: Fila del Excel sin tipo de cuenta
- **WHEN** se carga un Excel cuya fila no trae valor en la columna `TIPO_CUENTA`
- **THEN** `PROC_INS_SEMI_USR_EMP_VEND` inserta esa fila en `SEMI_USR_EMP_VEND` con `TIPO_CUENTA`
  en `NULL`

### Requirement: Validación del tipo de cuenta bancaria contra los valores permitidos
`PROC_VAL_SEMI_USR_EMP_VEND` SHALL validar, para cada fila de `SEMI_USR_EMP_VEND` de la transacción
en curso, que si `TIPO_CUENTA` viene informado (no `NULL`) su valor esté entre los permitidos por
el dominio `T_TIPO_CUENTA_BANCO` (`'Cuenta Corriente'`, `'Caja de Ahorro'`, `'Tarjeta de Debito'`,
`'Cuenta de Cheques'`, `'Cuenta clave'`, `'Cuenta Vista'`, `'Chequera Electrónica'`). Si no está
entre esos valores, SHALL registrar un mensaje de error en `SEMI_USR_EMP_VEND.MENSAJE_ERROR` y no
continuar con el alta de esa fila. Si `TIPO_CUENTA` es `NULL`, la fila SHALL considerarse válida
respecto de este campo (no es obligatorio).

#### Scenario: Tipo de cuenta con valor no permitido
- **WHEN** se valida (`btnValidar_CLICK`) una fila con `TIPO_CUENTA` que no está entre los valores
  permitidos por el dominio `T_TIPO_CUENTA_BANCO`
- **THEN** `PROC_VAL_SEMI_USR_EMP_VEND` actualiza `MENSAJE_ERROR` de esa fila con un mensaje que
  identifica el valor inválido, y la fila no se da de alta en `btnGuardar_CLICK`

#### Scenario: Tipo de cuenta con valor válido
- **WHEN** se valida una fila con `TIPO_CUENTA` que sí está entre los valores permitidos
- **THEN** `PROC_VAL_SEMI_USR_EMP_VEND` no marca error por este campo

### Requirement: Persistencia del tipo de cuenta bancaria en el Empleado
`PROC_INS_USR_EMP_VEND` SHALL incluir `TIPO_CUENTA` en el `INSERT` de `EMPLEADOS` al confirmar el
alta (`btnGuardar_CLICK`), tomando el valor de `SEMI_USR_EMP_VEND.TIPO_CUENTA` de la fila en
proceso (incluyendo `NULL` cuando no fue informado).

#### Scenario: Alta de empleado con tipo de cuenta bancaria
- **WHEN** se confirma la importación (`btnGuardar_CLICK`) de una fila validada con `TIPO_CUENTA`
  informado
- **THEN** el `EMPLEADOS` generado queda con `TIPO_CUENTA` igual al de la fila de staging

#### Scenario: Alta de empleado sin tipo de cuenta bancaria
- **WHEN** se confirma la importación de una fila validada sin `TIPO_CUENTA`
- **THEN** el `EMPLEADOS` generado queda con `TIPO_CUENTA` en `NULL`
