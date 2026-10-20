## Purpose

Define cuándo el control Tipo de Servicio (`ddlTipSer`) del formulario `funeraria_datos_generales`
debe quedar bloqueado para edición según la instalación (precompilador) activa, evitando que se
modifique un dato que para ciertos clientes no debe cambiar una vez cargado.

## ADDED Requirements

### Requirement: Bloqueo del control Tipo de Servicio en PRJ_PLENITUD
El formulario `funeraria_datos_generales` SHALL deshabilitar el control `ddlTipSer` ("Tipo de
Servicio") para edición del usuario cuando la instalación activa sea `PRJ_PLENITUD`
(`existePrecompilador("PRJ_PLENITUD")` verdadero).

#### Scenario: Instalación PRJ_PLENITUD bloquea el control
- **WHEN** se carga el evento `onLoad` de `funeraria_datos_generales` y la instalación activa es
  `PRJ_PLENITUD`
- **THEN** el control `ddlTipSer` (select ajax) queda deshabilitado para edición: no permite abrir
  el desplegable de opciones ni limpiar la selección

#### Scenario: Valor cargado se sigue visualizando estando bloqueado
- **WHEN** el registro tiene un Tipo de Servicio ya cargado y la instalación activa es
  `PRJ_PLENITUD`
- **THEN** el control `ddlTipSer` muestra el valor cargado (texto y código) aunque esté
  deshabilitado para edición

### Requirement: Control editable en el resto de las instalaciones
El formulario `funeraria_datos_generales` SHALL mantener el control `ddlTipSer` editable para el
usuario en cualquier instalación distinta de `PRJ_PLENITUD`.

#### Scenario: Instalación distinta de PRJ_PLENITUD mantiene el control editable
- **WHEN** se carga el evento `onLoad` de `funeraria_datos_generales` y la instalación activa NO es
  `PRJ_PLENITUD`
- **THEN** el control `ddlTipSer` permanece habilitado para edición, igual que su comportamiento
  actual
