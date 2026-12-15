# colorpicker-color-web Specification

## Purpose

Permitir cargar `TIPOS_CONTRATOS.COLOR_WEB` desde el ABM `abm/tipos_contratos` con un selector de
color, en vez de requerir un `UPDATE` manual sobre la tabla.

## Requirements

### Requirement: Selector de color para COLOR_WEB
El formulario `abm/tipos_contratos` SHALL exponer un selector de color HTML5
(`COLOR_PICKER_WEB`) ligado, vía el campo hidden `COLOR_WEB` (`CAMPO = COLOR_WEB`), a la columna
`TIPOS_CONTRATOS.COLOR_WEB`.

#### Scenario: Elegir un color nuevo
- **WHEN** el usuario abre el selector `COLOR_PICKER_WEB` y elige un color
- **THEN** el campo hidden `COLOR_WEB` refleja el hex elegido (sin `#`)

### Requirement: El color elegido se persiste al guardar
Igual que en `abm/estados_deudas`, `FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD`
SHALL copiar el valor vigente del selector al campo hidden `COLOR_WEB` antes de que el ABM
persista el registro — evitando el bug detectado en `abm/estados_lugares`, donde ese paso está
comentado y el color nunca se guarda.

#### Scenario: Crear un tipo de contrato nuevo con color elegido
- **WHEN** el usuario crea un `TIPOS_CONTRATOS` nuevo, elige un color con `COLOR_PICKER_WEB` y
  guarda
- **THEN** la fila insertada tiene `COLOR_WEB` con el hex elegido (sin `#`)

#### Scenario: Modificar el color de un tipo de contrato existente
- **WHEN** el usuario abre un `TIPOS_CONTRATOS` existente, cambia el color con
  `COLOR_PICKER_WEB` y guarda
- **THEN** la fila actualizada tiene el nuevo `COLOR_WEB`

### Requirement: El color existente se precarga al editar
Al abrir un registro existente, `FORM_ONLOADRECORD` SHALL precargar el selector
`COLOR_PICKER_WEB` con el `COLOR_WEB` actual de la fila, si tiene uno cargado.

#### Scenario: Abrir un tipo de contrato con COLOR_WEB ya cargado
- **WHEN** el usuario abre un `TIPOS_CONTRATOS` cuyo `COLOR_WEB` no es `NULL`
- **THEN** `COLOR_PICKER_WEB` muestra ese color como valor inicial

#### Scenario: Abrir un tipo de contrato sin COLOR_WEB cargado
- **WHEN** el usuario abre un `TIPOS_CONTRATOS` cuyo `COLOR_WEB` es `NULL` (caso de los 44 tipos
  actuales, ninguno tiene color cargado hoy)
- **THEN** `COLOR_PICKER_WEB` no falla ni rompe la carga del registro (queda sin valor
  preseleccionado)
