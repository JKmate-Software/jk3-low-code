# Spec Delta

## Purpose

Define cuándo un renglón de `abm/asientos_modulos` lleva centro de costo, cómo se carga su distribución durante la
edición del asiento y qué pasa con ella cuando cambia la cuenta del renglón.

## ADDED Requirements

### Requirement: Criterio único de cuenta con centro de costo
El botón "C.C" de la grilla `CONTROL_FORM_5541` (`PROC_GET_RESULTO_IMP_CC`) y el modal `MODAL_CENTRO_COSTO`
(`PROC_GET_DIST_CENTROS`) SHALL considerar que una cuenta asigna centro de costo si tiene filas en
`ASIGNACION_CENTROS_CUENTAS` o si `CUENTAS.ASIGNA_CENTRO_COSTO = 1`.

#### Scenario: Cuenta con centros asignados y sin la marca
- **WHEN** un renglón grabado con importe tiene una cuenta con `ASIGNA_CENTRO_COSTO = 0` y centros en
  `ASIGNACION_CENTROS_CUENTAS` (en DESARROLLO, 369 "Anticipo Aguinaldo"; en Tepic, 290 "Construcción (Criptas)"), sin
  distribución cargada
- **THEN** se muestra el botón "C.C" en rojo y, al presionarlo, el modal se abre con los centros de esa cuenta

#### Scenario: Cuenta con la marca y sin centros asignados
- **WHEN** se presiona "C.C" en un renglón cuya cuenta tiene `ASIGNA_CENTRO_COSTO = 1` y ninguna fila en
  `ASIGNACION_CENTROS_CUENTAS` (en DESARROLLO, 238 "Costo de Ventas Activos Fijos")
- **THEN** el modal no se abre y un `BSAlert` nombra la cuenta e indica que hay que asignarle centros de costo

#### Scenario: Cuenta que no asigna centro de costo
- **WHEN** la cuenta del renglón tiene `ASIGNA_CENTRO_COSTO` en 0 o nulo y ninguna fila en `ASIGNACION_CENTROS_CUENTAS`
- **THEN** el renglón no muestra el botón "C.C"

### Requirement: Centro de costo según la cuenta en edición
Para un renglón ya grabado en `DET_ASIENTOS_MODULOS`, el sistema SHALL mostrar el botón "C.C" y abrir el modal según
la cuenta que muestra la grilla, aunque el cambio de cuenta todavía no se haya guardado.

#### Scenario: Cambio a una cuenta que asigna centros
- **WHEN** en modificación se cambia la cuenta de un renglón por una que asigna centros de costo y se confirma la fila,
  sin guardar el asiento
- **THEN** el renglón muestra "C.C" en rojo y el modal se abre con la cuenta nueva, sus centros y el importe del renglón

#### Scenario: Cambio a una cuenta que no asigna centros
- **WHEN** en modificación se cambia la cuenta de un renglón por una que no asigna centros de costo y se confirma la fila
- **THEN** el renglón deja de mostrar "C.C"

#### Scenario: Importe con formato de la empresa
- **WHEN** en el renglón se tipeó el importe con el formato de la empresa (`1.234,50` en DESARROLLO, `1,234.50` en
  Tepic), se confirmó la fila y se presiona "C.C"
- **THEN** el total a imputar del modal es 1234.50

### Requirement: Grabar la distribución conserva la edición en curso
Al grabar la distribución desde el modal, el sistema SHALL cerrar el modal y actualizar el botón "C.C" sin recargar la
página, y MUST NOT descartar los demás cambios sin guardar del asiento.

#### Scenario: Otros renglones modificados
- **WHEN** hay otro renglón con la leyenda cambiada sin guardar y se graba la distribución de un renglón cuya cuenta
  se cambió
- **THEN** el botón de ese renglón pasa a verde y la leyenda cambiada sigue en la grilla

#### Scenario: Guardado posterior del asiento
- **WHEN** después de grabar la distribución se guarda el asiento
- **THEN** `DET_ASIENTOS_MODULOS` queda con la cuenta nueva y con los demás cambios de la grilla, sin renglones
  duplicados ni perdidos, e `IMPUTACIONES_DET_MOD` conserva la distribución grabada

### Requirement: Sin distribución huérfana al guardar
Al guardar el asiento, `PROC_IMPUTAC_DET_MOD_DESDESEMI` SHALL conservar en `IMPUTACIONES_DET_MOD` solo la distribución
de los renglones que existen en `DET_ASIENTOS_MODULOS` con el mismo `COD_ASIENTO`, `ITEM` y `COD_CUENTA`.

#### Scenario: Cambio de cuenta sin redistribuir
- **WHEN** se cambia la cuenta de un renglón con distribución y se guarda el asiento sin abrir el modal
- **THEN** no quedan filas de la cuenta anterior en `IMPUTACIONES_DET_MOD` para ese renglón y, si la cuenta nueva asigna
  centros de costo, el botón "C.C" queda en rojo

#### Scenario: Renglón eliminado
- **WHEN** se elimina un renglón con distribución y se guarda el asiento
- **THEN** la distribución de los demás renglones se conserva

#### Scenario: Asiento sin cambios de cuenta
- **WHEN** se guarda un asiento sin cambiar cuentas ni eliminar renglones
- **THEN** `IMPUTACIONES_DET_MOD` queda con las mismas filas, importes y porcentajes que antes
