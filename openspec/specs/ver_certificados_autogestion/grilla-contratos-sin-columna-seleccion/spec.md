# grilla-contratos-sin-columna-seleccion Specification

## Purpose

Define que la grilla de contratos del formulario `abm/verCertificadosAutogestion` no debe
mostrar una columna de selección de fila, ya que ninguna funcionalidad del formulario depende de
la fila seleccionada.

## Requirements

### Requirement: Grilla de contratos sin columna de selección
El sistema SHALL no mostrar la columna de selección de fila (checkbox/radio) en la grilla
`GRID_CONTRATOS` del formulario `abm/verCertificadosAutogestion`.

#### Scenario: Carga de la grilla de contratos
- **WHEN** el formulario `abm/verCertificadosAutogestion` carga los contratos del cliente en
  `GRID_CONTRATOS` (evento `FORM_ONLOAD`, webservice `PROC_GET_CONFI_CUOTA_PER_X_CLIE`)
- **THEN** la grilla se muestra sin columna de selección de fila, mostrando únicamente las
  columnas Nro. Contrato, Descripción, Fecha de Inicio, Importe y Certificado
