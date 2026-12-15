# tipo-servicio-otorgado-servicios-contratos Specification

## Purpose

Permite ver, en la pestaña Servicios Contratos de Consulta General de Cliente, qué tipo de servicio
otorgó cada contrato/propuesta del cliente, dato que hoy no se muestra en ningún lugar de esa grilla.

## Requirements

### Requirement: La grilla GrillaServiciosContratos muestra el tipo de servicio otorgado
La grilla `GrillaServiciosContratos` (control `CONTROL_FORM_10020268`, ID grid `10020303`) SHALL
mostrar, para cada contrato/propuesta listado, la descripción del tipo de servicio otorgado
correspondiente al servicio de sepelio de ese contrato.

#### Scenario: Contrato con servicio de sepelio asociado
- **WHEN** el usuario consulta un cliente cuyos contratos listados en `GrillaServiciosContratos`
  tienen un servicio de sepelio vinculado (`SERVICIOS_SEPELIOS_CONTRATOS.COD_SERVICIO_SEPELIO` con
  `SERVICIO_SEPELIO.COD_TIPO_SERVICIO` asignado)
- **THEN** la fila correspondiente muestra la descripción de `TIPO_SERVICIO.DESCRIPCION` para ese
  `COD_TIPO_SERVICIO`

#### Scenario: Contrato sin servicio de sepelio asociado
- **WHEN** un contrato listado en `GrillaServiciosContratos` no tiene servicio de sepelio vinculado
- **THEN** la columna de tipo de servicio otorgado se muestra vacía para esa fila, sin generar error
