# Spec Delta

## Purpose

Permite cambiar el tipo de un comprobante de proveedor ya cargado desde `abm/modificarComprobantesProveedores`,
validando que no quede duplicado y sin guardar nada cuando el cambio se rechaza.

## ADDED Requirements

### Requirement: Aplicación del tipo de comprobante elegido
Al presionar Modificar (`CONTROL_FORM_111122803`) con un tipo elegido en `ddlTipoComprobanteNuevo` distinto del
actual, el formulario SHALL validarlo con `ValidarNroComp` (`PROC_CTRL_NRO_COMPPROV`) y, si la primera fila devuelve
`RESULTADO` 1, SHALL enviarlo como `CODTIPOCOMPNUEVO` a `PROC_UPDATE_COMP_PROVEEDORES`, que lo graba en
`COMPROBANTES_PROVEEDORES.COD_TIPO_COMPROBANTE`.

#### Scenario: Cambio de tipo válido
- **WHEN** el usuario carga el comprobante `0-0000-BE59DF40` (tipo "Factura Cajas Chicas"), elige otro tipo de
  factura en `ddlTipoComprobanteNuevo` y presiona Modificar
- **THEN** se muestra "Proceso realizado exitosamente", al recargar `lblTipoComprobante` muestra el tipo elegido y
  `COMPROBANTES_PROVEEDORES.COD_TIPO_COMPROBANTE` del comprobante es el nuevo

#### Scenario: Sin tipo elegido
- **WHEN** el usuario deja `ddlTipoComprobanteNuevo` en "...Seleccionar..." y presiona Modificar
- **THEN** no se llama a `ValidarNroComp`, se guardan el resto de los datos y el tipo del comprobante no cambia

#### Scenario: Mismo tipo que el actual
- **WHEN** el usuario elige en `ddlTipoComprobanteNuevo` el mismo tipo que ya tiene el comprobante y presiona Modificar
- **THEN** no se llama a `ValidarNroComp`, se guardan el resto de los datos y el tipo del comprobante no cambia

### Requirement: Rechazo del tipo elegido sin guardado parcial
Si `ValidarNroComp` devuelve `RESULTADO` distinto de 1, responde sin filas o falla la llamada, el formulario SHALL
mostrar el motivo con `BSAlert` (`MENSAJE` de `PROC_CTRL_NRO_COMPPROV` o el error de la llamada) y SHALL cancelar el
guardado completo: no llama a `PROC_UPDATE_COMP_PROVEEDORES` ni muestra "Proceso realizado exitosamente".

#### Scenario: Ya existe un comprobante con ese número y tipo
- **WHEN** el proveedor ya tiene otro comprobante con el mismo número y el tipo elegido, y el usuario presiona Modificar
- **THEN** se muestra "Ya se ha cargado el comprobante de este Proveedor" y ningún dato del comprobante cambia

#### Scenario: Falla la validación
- **WHEN** la llamada a `ValidarNroComp` falla o no devuelve filas
- **THEN** se muestra un `BSAlert` con el error y ningún dato del comprobante cambia
