## Purpose

Permite registrar y consultar, dentro del formulario Ser Sala, observaciones de instalación del
operativo en sala (armado, particularidades, indicaciones para los operadores) asociadas al servicio
de sepelio que se está gestionando.

## ADDED Requirements

### Requirement: Captura de observaciones de instalación en la solapa Instalación
El formulario Ser Sala (100385005-ser_sala) SHALL mostrar, en la solapa "Instalación", un control de
texto para observaciones de instalación, ubicado antes del panel "Funciones de Operadores
Instalación" (antes de CONTROL_FORM_11185538, dentro de CONTROL_FORM_11185492).

#### Scenario: El usuario carga una observación de instalación
- **WHEN** el usuario escribe texto en el control de observaciones de instalación y guarda el
  servicio (ejecuta el webservice `Insertar_Datos_Ser_Sala`)
- **THEN** el texto se persiste en `SERVICIO_SEPELIO.OBSERVA_INST_SERV` para ese
  `COD_SERVICIO_SEPELIO`

### Requirement: Recuperación de la observación de instalación existente
Al reabrir un servicio ya cargado, el formulario Ser Sala SHALL mostrar en el control de
observaciones de instalación el valor actual de `SERVICIO_SEPELIO.OBSERVA_INST_SERV`, obtenido del
webservice `Get_Detalle_Ser_Sep`.

#### Scenario: El usuario reabre un servicio con una observación ya cargada
- **WHEN** el usuario abre un servicio de sepelio existente que ya tiene un valor guardado en
  `OBSERVA_INST_SERV`
- **THEN** el control de observaciones de instalación en la solapa Instalación muestra ese valor

#### Scenario: El usuario reabre un servicio sin observación cargada
- **WHEN** el usuario abre un servicio de sepelio existente cuyo `OBSERVA_INST_SERV` es NULL
- **THEN** el control de observaciones de instalación se muestra vacío
