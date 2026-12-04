## MODIFIED Requirements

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
