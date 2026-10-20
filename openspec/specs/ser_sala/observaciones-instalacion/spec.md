# ser_sala/observaciones-instalacion Specification

## Purpose

Permite registrar y consultar, dentro del formulario Ser Sala (100385005-ser_sala), observaciones de
instalación del operativo en sala (armado, particularidades, indicaciones para los operadores)
asociadas al servicio de sepelio que se está gestionando.

## Requirements

### Requirement: Captura de observaciones de instalación en la solapa Instalación
El formulario Ser Sala (100385005-ser_sala) SHALL mostrar, en la solapa "Instalación"
(`CONTROL_FORM_11185805`), el control de texto `OBSERVA_INST_SERV` (TEXTAREA), ubicado antes del
panel "Funciones de Operadores Instalación" (`CONTROL_FORM_11185538`), dentro del contenedor
`CONTROL_FORM_11185492`.

#### Scenario: El usuario carga una observación de instalación
- **WHEN** el usuario escribe texto en el control `OBSERVA_INST_SERV` y hace clic en "Guardar
  Cambios" (`CONTROL_FORM_100381314`, que ejecuta el webservice `Insertar_Datos_Ser_Sala`)
- **THEN** el texto se persiste en `SERVICIO_SEPELIO.OBSERVA_INST_SERV` para ese
  `COD_SERVICIO_SEPELIO`

### Requirement: Recuperación de la observación de instalación existente
Al reabrir un servicio ya cargado, el formulario Ser Sala SHALL mostrar en el control
`OBSERVA_INST_SERV` el valor actual de `SERVICIO_SEPELIO.OBSERVA_INST_SERV`, obtenido del webservice
`Get_Detalle_Ser_Sep` (que envuelve `PROC_GET_DETALLE_SERV_SEPELIO`) y pintado por `cargarGrid()` en
`FORM_SCRIPTS.js`.

#### Scenario: El usuario reabre un servicio con una observación ya cargada
- **WHEN** el usuario abre un servicio de sepelio existente que ya tiene un valor guardado en
  `OBSERVA_INST_SERV`
- **THEN** el control `OBSERVA_INST_SERV` en la solapa Instalación muestra ese valor

#### Scenario: El usuario reabre un servicio sin observación cargada
- **WHEN** el usuario abre un servicio de sepelio existente cuyo `OBSERVA_INST_SERV` es NULL
- **THEN** el control `OBSERVA_INST_SERV` se muestra vacío
