# tercero-asiento-modulo Specification

## Purpose

Mostrar en el ABM de asientos de módulo, como dato de solo lectura, a qué proveedor o cliente corresponde
el asiento, resuelto desde su comprobante de origen.

## Requirements

### Requirement: Resolución del tercero de un asiento de módulo
`PROC_GET_TERCERO_X_ASIENTO_MOD(P_COD_ASIENTO_MODULO)` SHALL devolver una sola fila con `TIPO_TERCERO`,
`TERCERO`, `DOCUMENTO`, `RESULTADO` y `MENSAJE_ERROR`. Si `ASIENTOS_MODULOS.COD_COMPROBANTE_PROVEEDOR` no es
nulo, el tercero SHALL ser `PROVEEDORES.RAZON_SOCIAL` / `PROVEEDORES.CUIT` con `TIPO_TERCERO = 'Proveedor'`;
si no, y hay `COD_TALONARIO` + `NRO_COMPROBANTE`, SHALL ser `CLIENTES.NOMBRE` / `CLIENTES.NRO_DOCUMENTO` del
comprobante en `COMPROBANTES` con `TIPO_TERCERO = 'Cliente'`. En cualquier otro caso `TIPO_TERCERO`,
`TERCERO` y `DOCUMENTO` SHALL ser nulos con `RESULTADO = 1`. El SP MUST NOT escribir datos.

#### Scenario: Asiento de compras
- **WHEN** se invoca con `P_COD_ASIENTO_MODULO = 1332082` (asiento con `COD_COMPROBANTE_PROVEEDOR`)
- **THEN** devuelve `TIPO_TERCERO = 'Proveedor'`, `TERCERO = 'OMNI S.A.'`, `DOCUMENTO = '20234309162'`, `RESULTADO = 1`

#### Scenario: Asiento de ventas
- **WHEN** se invoca con `P_COD_ASIENTO_MODULO = 1332084` (asiento con `COD_TALONARIO` + `NRO_COMPROBANTE`)
- **THEN** devuelve `TIPO_TERCERO = 'Cliente'`, `TERCERO = 'CASTILLO ISACIA'`, `DOCUMENTO = '5597778'`, `RESULTADO = 1`

#### Scenario: Asiento sin tercero
- **WHEN** se invoca con `P_COD_ASIENTO_MODULO = 1331984` (sin comprobante de proveedor ni talonario/número)
- **THEN** devuelve `TIPO_TERCERO`, `TERCERO` y `DOCUMENTO` nulos y `RESULTADO = 1`

#### Scenario: Parámetro nulo
- **WHEN** se invoca con `P_COD_ASIENTO_MODULO` nulo
- **THEN** devuelve `RESULTADO = 0` y un `MENSAJE_ERROR` no vacío

### Requirement: Visualización del tercero al abrir un asiento
Al cargar un registro en `abm/asientos_modulos` (`FORM_ONLOADRECORD`, y `FORM_ONLOAD` con `ABMForm.clave`
cuando el ABM se abre por URL con `clave`), el formulario SHALL consultar el webservice
`PROC_GET_TERCERO_X_ASIENTO_MOD` y, si `TERCERO` tiene valor, mostrar en el panel `CONTROL_FORM_10084194`
los controles `terceroAsiento` y `documentoTercero` con sus valores, titulados "Proveedor" y
"CUIT/NIT" cuando `TIPO_TERCERO = 'Proveedor'`, o "Cliente" y "Nro. Documento" cuando es `'Cliente'`. Si no
hay tercero, si `RESULTADO = 0`, o si no hay registro cargado (alta nueva), los controles SHALL quedar ocultos.

#### Scenario: Abrir un asiento de compras
- **WHEN** se abre el asiento 1332082 (directo o desde "Ver Asiento" de `generadorAsientosCompras`)
- **THEN** se ven "Proveedor: OMNI S.A." y "CUIT/NIT: 20234309162"

#### Scenario: Abrir un asiento de ventas
- **WHEN** se abre el asiento 1332084 (directo o desde "Ver Asiento" de `administradorAsientosVentas`)
- **THEN** se ven "Cliente: CASTILLO ISACIA" y "Nro. Documento: 5597778"

#### Scenario: Asiento sin tercero
- **WHEN** se abre el asiento 1331984
- **THEN** los controles de tercero y documento no se muestran

#### Scenario: Alta nueva
- **WHEN** se inicia el alta de un asiento nuevo
- **THEN** los controles de tercero y documento no se muestran

#### Scenario: Navegar entre registros
- **WHEN** se pasa de un asiento con tercero a uno sin tercero
- **THEN** los controles se ocultan y no conservan el valor del asiento anterior

### Requirement: Los datos del tercero no se graban ni se editan
Los controles `terceroAsiento` y `documentoTercero` SHALL estar deshabilitados y MUST NOT tener `CAMPO` asociado: insertar,
modificar y eliminar un asiento SHALL comportarse igual que antes del cambio.

#### Scenario: Modificar un asiento con tercero visible
- **WHEN** se abre el asiento 1332082, se pasa a modificar y se guarda
- **THEN** el guardado termina sin error, `ASIENTOS_MODULOS` y `DET_ASIENTOS_MODULOS` no reciben datos del tercero y los controles no se pueden editar
