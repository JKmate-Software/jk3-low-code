# aviso-centro-costo-al-guardar Specification

## Purpose

Avisa al usuario de Asientos Módulos, después de guardar un asiento modificado, qué cuentas que asignan centro
de costo quedaron sin distribuir o con una distribución que no suma 100 %, según lo efectivamente grabado.

## Requirements

### Requirement: Aviso de centros de costo después de guardar
Con el precompilador `PRJ_PLENITUD`, al terminar de guardar la modificación de un asiento, `onAfterUpdateRecord`
SHALL ejecutar `PROC_VAL_CC_ASIENTO_MODULO` con el `COD_ASIENTO` guardado, después de
`PROC_IMPUTAC_DET_MOD_DESDESEMI`, y, si devuelve `RESULTADO` 0, mostrar su `MENSAJE_ERROR` con `BSAlert`. Como la
plataforma recarga la página al terminar `onAfterUpdateRecord`, el aviso se SHALL mostrar en `onLoad`, una sola vez
y solo si el asiento abierto es el guardado.

#### Scenario: Renglón con cuenta que asigna centro de costo sin distribuir
- **WHEN** con `PRJ_PLENITUD` se guarda un asiento modificado con un renglón cuya cuenta tiene
  `CUENTAS.ASIGNA_CENTRO_COSTO = 1` y sin filas en `IMPUTACIONES_DET_MOD` para ese `COD_ASIENTO` e `ITEM`
- **THEN** el asiento queda guardado y se ve un `BSAlert` "Las siguientes cuentas no tienen CC: <cuenta>"

#### Scenario: Cuenta cambiada en la grilla antes de guardar
- **WHEN** se cambia en `CONTROL_FORM_5541` la cuenta de un renglón distribuido por otra que asigna centro de
  costo, sin redistribuirlo, y se guarda
- **THEN** el `BSAlert` nombra la cuenta nueva (la grabada), no la anterior

#### Scenario: Distribución que no suma 100 %
- **WHEN** se guarda un asiento con un renglón cuyas filas de `IMPUTACIONES_DET_MOD` no suman 100 en `PORCENTAJE`
- **THEN** se ve un `BSAlert` "Las siguientes cuentas no distribuyen el 100% en CC: <cuenta>"

#### Scenario: Asiento completo
- **WHEN** se guarda un asiento cuyos renglones con cuenta que asigna centro de costo están distribuidos al 100 %
- **THEN** no se muestra ningún aviso de centros de costo

#### Scenario: Instalación sin PRJ_PLENITUD
- **WHEN** se guarda un asiento modificado en una instalación sin el precompilador `PRJ_PLENITUD`
- **THEN** no se ejecuta `PROC_VAL_CC_ASIENTO_MODULO` ni se muestra el aviso

#### Scenario: Refresco de la página después del aviso
- **WHEN** después de ver el aviso se refresca la página del asiento
- **THEN** el aviso no se vuelve a mostrar

### Requirement: El aviso no bloquea el guardado
El aviso de centros de costo SHALL ser informativo: no impide ni revierte el guardado del asiento, y no se
SHALL mostrar antes de guardar (`onBeforeUpdateRecord` ya no ejecuta la validación).

#### Scenario: Guardado con cuentas sin distribuir
- **WHEN** se guarda un asiento modificado con cuentas que asignan centro de costo sin distribuir
- **THEN** los cambios quedan grabados en `DET_ASIENTOS_MODULOS` y el aviso aparece después del guardado,
  no antes

#### Scenario: Sin alert nativo
- **WHEN** se guarda cualquier asiento modificado
- **THEN** no aparece ningún `alert` nativo del navegador con el texto de `PROC_VAL_CC_ASIENTO_MODULO`

### Requirement: Error al ejecutar la validación
Si la llamada a `PROC_VAL_CC_ASIENTO_MODULO` falla, el formulario SHALL mostrar el error con `BSAlert`, sin
afectar el guardado ya hecho.

#### Scenario: Falla del webservice
- **WHEN** la llamada a `PROC_VAL_CC_ASIENTO_MODULO` vuelve por el callback de error
- **THEN** se ve un `BSAlert` con el detalle del error y el asiento sigue guardado
