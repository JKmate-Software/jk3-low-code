# visualizar-certificado-pestana-nueva Specification

## Purpose

Define cómo se visualiza el certificado de un contrato desde el formulario
`abm/verCertificadosAutogestion`: en una pestaña nueva del navegador en vez de una modal
embebida, con el mismo comportamiento en cualquier dispositivo.

## Requirements

### Requirement: Apertura del certificado en pestaña nueva
El sistema SHALL abrir el certificado del contrato en una pestaña nueva del navegador al hacer
click en el botón "Imprimir" de la columna `ACCION_CERTIFICADO` de la grilla `GRID_CONTRATOS`,
en el formulario `abm/verCertificadosAutogestion`, en vez de mostrarlo en la modal
`MODAL_CERTIFICADO`.

#### Scenario: Click en el botón Imprimir de un contrato
- **WHEN** el usuario hace click en el botón "Imprimir" de una fila de `GRID_CONTRATOS` cuyo
  `COD_CONFIGURACION` es `codConfiguracion`
- **THEN** el sistema abre en una pestaña nueva del navegador la URL
  `https://ventas.ramonoviedo.com.ar:9090/cliente/contrato/contratopdf?codConfiguracion=<codConfiguracion>`
- **AND** la modal `MODAL_CERTIFICADO` no se muestra

#### Scenario: Comportamiento igual en cualquier dispositivo
- **WHEN** el usuario hace click en el botón "Imprimir" desde un navegador mobile o desktop
- **THEN** el sistema abre el certificado en una pestaña nueva del navegador de la misma forma,
  sin distinguir el tipo de dispositivo
