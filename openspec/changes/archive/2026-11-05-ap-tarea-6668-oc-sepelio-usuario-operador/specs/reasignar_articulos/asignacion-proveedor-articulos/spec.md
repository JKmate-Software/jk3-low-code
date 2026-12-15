## ADDED Requirements

### Requirement: Orden generada con el usuario que operó
Cada orden de compra que genera **Guardar Cambios** (`CONTROL_FORM_100381505`) vía
`Insertar_Orden_Serv_Sep` (`PROC_GENE_ORDENES_SERV_SEP_JK3`) SHALL quedar grabada en
`COMPROBANTES_PROVEEDORES.COD_USUARIO` con el usuario logueado que presionó el botón, el mismo que
queda en `CIRCUITO_PROCESO_HISTORIAL.COD_USUARIO` del proceso inicial del circuito. El SP NO SHALL
grabar un usuario fijo.

#### Scenario: Usuario no admin genera una orden
- **WHEN** un usuario con `COD_USUARIO = 1040` presiona Guardar Cambios y se genera una orden
- **THEN** el registro de `COMPROBANTES_PROVEEDORES` de esa orden queda con `COD_USUARIO = 1040` y no con `0` (`admin`)

#### Scenario: Varias órdenes en un mismo guardado
- **WHEN** el guardado genera dos órdenes porque hay dos proveedores distintos
- **THEN** las dos órdenes quedan con el `COD_USUARIO` del usuario que operó

#### Scenario: Cabecera e historial coinciden
- **WHEN** se genera una orden desde el formulario
- **THEN** `COMPROBANTES_PROVEEDORES.COD_USUARIO` es igual al `COD_USUARIO` del primer registro de `CIRCUITO_PROCESO_HISTORIAL` de ese `COD_COMPROBANTE_PROVEEDOR`
