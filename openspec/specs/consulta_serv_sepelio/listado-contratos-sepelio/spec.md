# listado-contratos-sepelio Specification

## Purpose

Dar acceso directo a los contratos de previsión de un servicio sepelio desde el panel de acciones
de `consulta_serv_sepelio`, mismo patrón que el acceso existente a contratos de prenecesidad.

## Requirements

### Requirement: Botón de acceso a contratos de previsión
El sistema SHALL mostrar, en el panel de acciones de `consulta_serv_sepelio`, un botón nuevo que
navegue a `funeraria_contratos_prevision` para el `COD_SERVICIO_SEPELIO` consultado, visible
únicamente cuando `TIPO_SERVICIO.CONTRATOS_PREV_UTILI = 1` para el tipo de servicio de ese servicio
-- mismo patrón que el botón "Contratos" existente (`TAB_CON`), condicionado por
`TIPO_SERVICIO.PERMITE_MODIF_CONTRATOS`.

#### Scenario: Tipo de servicio habilita contratos de previsión
- **WHEN** se consulta un `COD_SERVICIO_SEPELIO` cuyo `TIPO_SERVICIO.CONTRATOS_PREV_UTILI` es `1`
- **THEN** el panel de acciones muestra el botón de contratos de previsión

#### Scenario: Tipo de servicio no habilita contratos de previsión
- **WHEN** se consulta un `COD_SERVICIO_SEPELIO` cuyo `TIPO_SERVICIO.CONTRATOS_PREV_UTILI` es `0` o
  `NULL`
- **THEN** el panel de acciones NO muestra el botón de contratos de previsión

#### Scenario: Click en el botón de contratos de previsión
- **WHEN** el usuario hace click en el botón de contratos de previsión
- **THEN** el sistema navega a `/abm/funeraria_contratos_prevision` para el `COD_SERVICIO_SEPELIO`
  consultado
