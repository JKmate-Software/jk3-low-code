## ADDED Requirements

### Requirement: Título del panel de datos del servicio
El panel que agrupa los datos autocargados del servicio (`PANEL_ENCABEZADO`,
`COD_PROCESO_SISTEMA_CONTROL` 11258290) SHALL mostrarse con el título "Datos del servicio".

#### Scenario: Apertura del formulario
- **WHEN** se abre `observacionesRetiroExtinto`
- **THEN** el primer panel (`PANEL_ENCABEZADO`) muestra el título "Datos del servicio" y ya no
  "Encabezado"
