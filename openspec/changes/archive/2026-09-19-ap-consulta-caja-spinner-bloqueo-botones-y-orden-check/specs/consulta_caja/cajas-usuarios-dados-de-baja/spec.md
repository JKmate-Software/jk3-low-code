## MODIFIED Requirements

### Requirement: Checkbox opt-in para incluir usuarios de baja
El control `Cb_Usuario` de `ConsultaCaja` SHALL mostrar un checkbox "Incluir usuarios dados de baja"
únicamente cuando `VER_TODAS_CAJAS_RESUELTO = 1`, y SHALL usarlo para controlar el parámetro
`INCLUIR_BAJAS` del dataset AJAX del combo. El checkbox `Chk_IncluirBajas` SHALL ubicarse dentro del
bloque de filtros `CONTROL_FORM_111121573` por encima del combo `Cb_Usuario`, de modo que el usuario
lo vea antes de abrir el combo.

#### Scenario: Ubicación del checkbox respecto del combo
- **WHEN** `ConsultaCaja` se renderiza para un usuario con `VER_TODAS_CAJAS_RESUELTO = 1`
- **THEN** `Chk_IncluirBajas` aparece por encima de `Cb_Usuario` dentro del bloque de filtros
  `CONTROL_FORM_111121573`, y `Cb_Usuario` queda por encima de `Cb_Empresa` y de los radios
  `OP_Abierta` / `OP_Cerrada`

#### Scenario: Usuario sin permiso no ve el checkbox
- **WHEN** `ConsultaCaja` carga para un usuario con `VER_TODAS_CAJAS_RESUELTO = 0`
- **THEN** el checkbox "Incluir usuarios dados de baja" no se muestra —`CargarUsuarios` oculta su
  `.form-group` contenedor— y `Cb_Usuario` queda deshabilitado con el usuario propio preseleccionado,
  sin dejar un hueco por encima del combo

#### Scenario: Tildar el checkbox amplía la búsqueda
- **WHEN** un usuario con `VER_TODAS_CAJAS_RESUELTO = 1` tilda "Incluir usuarios dados de baja"
- **THEN** las búsquedas subsiguientes en `Cb_Usuario` incluyen usuarios con `FECHA_BAJA` vencida

#### Scenario: Destildar el checkbox limpia una selección de baja
- **WHEN** hay un usuario dado de baja seleccionado en `Cb_Usuario` y el checkbox "Incluir usuarios
  dados de baja" se destilda
- **THEN** la selección de `Cb_Usuario` se limpia (no queda un `COD_USUARIO` de baja seleccionado
  fuera del universo de búsqueda vigente)
