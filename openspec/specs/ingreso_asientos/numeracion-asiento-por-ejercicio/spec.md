# numeracion-asiento-por-ejercicio Specification

## Purpose

Define cómo el formulario `abm/ingreso_asientos` sugiere el código de un asiento nuevo: un correlativo que arranca en el asiento de apertura del ejercicio y no se comparte entre ejercicios ni entre empresas, porque la unicidad del asiento la da la terna `(CODIGO, COD_DATO_EJERCICIO, COD_EMPRESA)`.

## Requirements

### Requirement: El código sugerido corresponde al ejercicio y la empresa elegidos

Al dar de alta un asiento, el formulario SHALL sugerir en el control `codigo_asiento` (campo `CODIGO`) el valor `MAX(CODIGO) + 1` calculado sobre la tabla `ASIENTOS`, restringido a las filas cuyo `COD_DATO_EJERCICIO` y `COD_EMPRESA` coincidan con los seleccionados en los controles `ejercicio` (100202290) y `empresa` (100202289).

El cálculo SHALL resolverse en el procedure `PROC_GET_ASIENTO_PROX_CODIGO`, que MUST recibir el ejercicio y la empresa como parámetros de entrada y MUST NOT consultar la tabla `ASIENTOS_MODELOS`.

#### Scenario: Ejercicio activo con asientos ya cargados

- **WHEN** el usuario da de alta un asiento y elige el ejercicio 30 (`Ejercicio 2026`) y la empresa 5, cuyo `MAX(CODIGO)` en `ASIENTOS` es 519242
- **THEN** el control `codigo_asiento` muestra 519243

#### Scenario: Par ejercicio/empresa sin ningún asiento

- **WHEN** el usuario elige un ejercicio y una empresa para los que `ASIENTOS` no tiene ninguna fila
- **THEN** `PROC_GET_ASIENTO_PROX_CODIGO` devuelve `PROXIMO = 1` y el control `codigo_asiento` muestra 1

#### Scenario: El mismo código existe en otro ejercicio

- **WHEN** el usuario elige el ejercicio 30 y la empresa 5, y el código candidato ya existe en `ASIENTOS` bajo el ejercicio 2 y la misma empresa
- **THEN** el código sugerido ignora esa fila, porque `UK_ASIENTOS (CODIGO, COD_DATO_EJERCICIO, COD_EMPRESA)` admite repetir un código entre ejercicios distintos

### Requirement: El código se recalcula al cambiar el ejercicio o la empresa

Mientras el asiento está en alta, el formulario SHALL recalcular el código sugerido cada vez que cambia el valor del control `ejercicio` (100202290) o el del control `empresa` (100202289), sin exigir recargar el formulario.

Mientras alguno de los dos controles esté sin valor, el formulario SHALL dejar el control `codigo_asiento` vacío en lugar de sugerir un código calculado sin ese contexto.

#### Scenario: El usuario cambia de ejercicio después de ver un código

- **WHEN** el formulario ya muestra el código sugerido para el ejercicio 30 y el usuario pasa el control `ejercicio` al ejercicio 27
- **THEN** el control `codigo_asiento` pasa a mostrar el `MAX(CODIGO) + 1` del ejercicio 27 para la empresa seleccionada

#### Scenario: El usuario cambia de empresa

- **WHEN** el formulario ya muestra un código sugerido y el usuario cambia el valor del control `empresa`
- **THEN** el control `codigo_asiento` se recalcula para el nuevo par ejercicio/empresa

#### Scenario: Alta recién abierta, sin ejercicio ni empresa

- **WHEN** el usuario abre el formulario en alta y todavía no eligió ejercicio ni empresa
- **THEN** el control `codigo_asiento` está vacío y no se invoca el webservice `getProximoCodigoAsiento`

### Requirement: El código sugerido no se calcula al editar un asiento existente

Al abrir un asiento ya guardado, el formulario SHALL mostrar el `CODIGO` almacenado de ese asiento y MUST NOT reemplazarlo por un código sugerido, ni siquiera si el usuario cambia el ejercicio o la empresa del registro.

Esto MUST cumplirse también cuando la plataforma, al cargar el registro, dispara `ejercicio_ONSELECTITEM` (control `ejercicio`, 100202290) o `empresa_ONSELECTITEM` (control `empresa`, 100202289). Grabar una modificación MUST dejar el `CODIGO` del asiento en `ASIENTOS` sin cambios.

#### Scenario: Apertura de un asiento existente

- **WHEN** el usuario abre desde el browser un asiento ya guardado con `CODIGO = 519240`
- **THEN** el control `codigo_asiento` muestra 519240 y no se invoca `getProximoCodigoAsiento`

#### Scenario: La carga del registro dispara los eventos de los combos

- **WHEN** el usuario abre un asiento ya guardado y la plataforma, al completar `ejercicio` y `empresa` con los valores del registro, dispara `ejercicio_ONSELECTITEM` y `empresa_ONSELECTITEM`
- **THEN** el control `codigo_asiento` sigue mostrando el `CODIGO` guardado de ese asiento
- **AND** no se invoca `getProximoCodigoAsiento`

#### Scenario: El usuario cambia el ejercicio o la empresa de un asiento existente

- **WHEN** el usuario abre un asiento ya guardado y cambia el valor del control `ejercicio` o del control `empresa`
- **THEN** el control `codigo_asiento` conserva el `CODIGO` guardado y no se invoca `getProximoCodigoAsiento`

#### Scenario: Grabar una modificación no renumera el asiento

- **WHEN** el usuario abre un asiento ya guardado con `CODIGO = 519240`, modifica un dato que no es el código (por ejemplo, la leyenda o el importe de una fila manteniendo el balance) y guarda
- **THEN** la fila de `ASIENTOS` de ese `COD_ASIENTO` conserva `CODIGO = 519240`
