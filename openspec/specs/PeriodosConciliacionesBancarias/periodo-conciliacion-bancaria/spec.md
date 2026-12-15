# PeriodosConciliacionesBancarias/periodo-conciliacion-bancaria Specification

## Purpose

Define cómo se da de alta y se edita un período de conciliación bancaria en
`abm/PeriodosConciliacionesBancarias`: qué datos tiene (extracto del banco, movimientos del sistema,
saldo inicial), cómo se presentan y qué reglas se validan al guardarlo para que los pasos
siguientes del circuito trabajen sobre períodos coherentes.

## Requirements

### Requirement: Pantalla agrupada en secciones
El formulario SHALL presentar los datos de `CONCILIACIONES_BANCARIAS` en cuatro secciones con
título, en este orden: Cuenta (`ddlCuentasDeFondos`, `lblNombreBanco`), Extracto del banco
(`FECHA_EXTRACTO_DESDE`, `FECHA_EXTRACTO_HASTA`, `SALDO_INICIAL`), Movimientos del sistema a
conciliar (`FECHA_PENDIENTE_DESDE`, `FECHA_PENDIENTE_HASTA`) y Opción avanzada
(`ACUMULA_SALDO_CARTOLA`). Los campos y lo que se graba no cambian.

#### Scenario: Abrir un período
- **WHEN** el usuario abre un período en `abm/PeriodosConciliacionesBancarias`
- **THEN** ve las cuatro secciones con sus títulos y, dentro de "Extracto del banco", las fechas
  desde/hasta y el saldo inicial juntos

### Requirement: Rótulos que dicen qué es cada dato
El formulario SHALL rotular: `ddlCuentasDeFondos` como "Cuenta bancaria";
`FECHA_EXTRACTO_DESDE`/`_HASTA` como desde/hasta del extracto del banco; `SALDO_INICIAL`
(`saldoincial`) como saldo inicial según el extracto; `FECHA_PENDIENTE_DESDE`/`_HASTA` como
movimientos del sistema desde/hasta; y `ACUMULA_SALDO_CARTOLA` con un rótulo que indique que solo
cambia el cálculo del saldo final de la cartola.

#### Scenario: Distinguir los dos rangos de fechas
- **WHEN** el usuario mira las fechas del período
- **THEN** las del extracto dicen que son del banco y las de pendientes dicen que son de los
  movimientos del sistema

### Requirement: Estado del período visible
Al abrir un período, el formulario SHALL mostrar su estado: "Abierto" si `FECHA_CIERRE` es nula;
si no, "Cerrado el <FECHA_CIERRE>" con el `SALDO_FINAL`. En un alta SHALL mostrar "Nuevo".

#### Scenario: Período cerrado
- **WHEN** el usuario abre un período con `FECHA_CIERRE` y `SALDO_FINAL` cargados
- **THEN** ve "Cerrado el" con esa fecha y el saldo final

#### Scenario: Período abierto
- **WHEN** el usuario abre un período con `FECHA_CIERRE` nula
- **THEN** ve el estado "Abierto"

### Requirement: Obligatorios marcados según la tabla
`ddlCuentasDeFondos`, `CONTROL_FORM_111121379` (extracto desde), `CONTROL_FORM_111121378`
(extracto hasta), `CONTROL_FORM_111121387` (pendientes hasta) y `saldoincial` SHALL estar marcados
como obligatorios (`REQUERIDO = 1`), igual que sus columnas NOT NULL en `CONCILIACIONES_BANCARIAS`.
`FECHA_PENDIENTE_DESDE` sigue siendo opcional.

#### Scenario: Falta la cuenta
- **WHEN** el usuario intenta guardar un período sin elegir `ddlCuentasDeFondos`
- **THEN** el formulario no lo guarda y marca la cuenta como obligatoria

### Requirement: Validación del período antes de guardar
`FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD` SHALL validar el período con
`PROC_VAL_PERIODO_CONCILIACION` en una sola llamada y SHALL cancelar el guardado si devuelve
`RESULTADO = 0`, mostrando con `BSAlert` todos los problemas juntos. Si el webservice falla, SHALL
cancelar el guardado y mostrar el error.

#### Scenario: Período válido
- **WHEN** el usuario guarda un período con extracto 01/03/2026 a 31/03/2026 de una cuenta que no
  tiene otro período en esas fechas
- **THEN** `PROC_VAL_PERIODO_CONCILIACION` devuelve `RESULTADO = 1` y el período se guarda

#### Scenario: Varios problemas a la vez
- **WHEN** el usuario guarda un período con extracto desde 31/03/2026 y hasta 01/03/2026 y
  pendientes desde posterior a pendientes hasta
- **THEN** el guardado se cancela y un solo `BSAlert` lista los dos problemas

#### Scenario: Falla la validación
- **WHEN** el webservice `PROC_VAL_PERIODO_CONCILIACION` falla
- **THEN** el guardado se cancela y se muestra el error con `BSAlert`

### Requirement: Rangos de fechas ordenados
`PROC_VAL_PERIODO_CONCILIACION` SHALL rechazar `FECHA_EXTRACTO_DESDE` posterior a
`FECHA_EXTRACTO_HASTA`, y `FECHA_PENDIENTE_DESDE` (si está cargada) posterior a
`FECHA_PENDIENTE_HASTA`. Fechas iguales son válidas.

#### Scenario: Extracto invertido
- **WHEN** el extracto desde es 31/03/2026 y el hasta 01/03/2026
- **THEN** el guardado se cancela indicando que la fecha desde del extracto no puede ser posterior
  a la fecha hasta

### Requirement: Sin períodos superpuestos por cuenta
`PROC_VAL_PERIODO_CONCILIACION` SHALL rechazar un período cuyo rango
`FECHA_EXTRACTO_DESDE`..`FECHA_EXTRACTO_HASTA` se pise, aunque sea en un día, con el de otro
período de la misma `COD_CUENTA_FONDO`, indicando el `NRO_CONCILIACION` y las fechas del otro
período. Al editar, el propio período no cuenta. Los períodos ya superpuestos no se modifican.

#### Scenario: Período mensual dentro de uno anual
- **WHEN** la cuenta ya tiene un período con extracto 01/01/2026 a 31/12/2026 y el usuario carga
  otro con extracto 01/03/2026 a 31/03/2026
- **THEN** el guardado se cancela indicando el número y las fechas del período con el que se pisa

#### Scenario: Períodos contiguos
- **WHEN** la cuenta tiene un período hasta 28/02/2026 y el usuario carga otro desde 01/03/2026
- **THEN** no hay superposición y el período se guarda

#### Scenario: Otra cuenta, mismas fechas
- **WHEN** otra cuenta tiene un período con las mismas fechas de extracto
- **THEN** no cuenta como superposición

### Requirement: Período cerrado no se modifica
`PROC_VAL_PERIODO_CONCILIACION` SHALL rechazar guardar cambios sobre un período con `FECHA_CIERRE`
cargada, indicando la fecha de cierre.

#### Scenario: Editar un período cerrado
- **WHEN** el usuario modifica las fechas de un período cerrado el 05/04/2026 y guarda
- **THEN** el guardado se cancela indicando que el período está cerrado desde el 05/04/2026

### Requirement: Saldo inicial negativo admitido
El formulario SHALL aceptar un `SALDO_INICIAL` negativo (cuenta en sobregiro) y guardarlo tal cual.

#### Scenario: Cuenta en sobregiro
- **WHEN** el usuario carga un saldo inicial de -1500,00
- **THEN** el período se guarda con `SALDO_INICIAL = -1500`

### Requirement: Pendientes hasta propuesto desde el extracto
Al cargar `CONTROL_FORM_111121378` (extracto hasta), el formulario SHALL completar
`CONTROL_FORM_111121387` (pendientes hasta) con la misma fecha solo si está vacío.

#### Scenario: Pendientes hasta vacío
- **WHEN** el usuario carga extracto hasta 31/03/2026 y pendientes hasta está vacío
- **THEN** pendientes hasta queda en 31/03/2026

#### Scenario: Pendientes hasta ya cargado
- **WHEN** pendientes hasta ya tiene 15/03/2026 y el usuario cambia extracto hasta
- **THEN** pendientes hasta conserva 15/03/2026

### Requirement: Guía en pantalla
El formulario SHALL mostrar una guía plegable que explique los dos rangos de fechas con un ejemplo
de período mensual, el saldo inicial y para qué sirve `ACUMULA_SALDO_CARTOLA`.

#### Scenario: Consultar la guía
- **WHEN** el usuario despliega la guía
- **THEN** ve el ejemplo de período mensual con qué va en cada fecha
