# confirmacion-mail-automatica Specification

## Purpose

Asegura que el campo "Repita Mail" de `abm/actualizardatos` nunca quede vacío mientras exista un
valor en "Mail", reflejándolo automáticamente en vez de depender de que el usuario lo retipee a
mano.

## Requirements

### Requirement: Repita Mail se sincroniza automáticamente con Mail
El sistema DEBE completar y actualizar el control Repita Mail (`EMAILREPITE_`) con el mismo valor
del control Mail (`EMAIL_`) tanto en la carga inicial de datos del formulario como ante cualquier
edición posterior de Mail por parte del usuario. El control Repita Mail sigue siendo editable por
el usuario después de sincronizarse.

#### Scenario: Repita Mail se completa al cargar el formulario
- **WHEN** `CargarDatos()` completa el control Mail (`EMAIL_`) con el mail existente del cliente
- **THEN** el control Repita Mail (`EMAILREPITE_`) queda con el mismo valor, sin quedar vacío

#### Scenario: Repita Mail se actualiza si el usuario edita Mail
- **WHEN** el usuario modifica el valor de Mail (`EMAIL_`) y sale del control (evento
  `EMAIL_BLUR`)
- **THEN** Repita Mail (`EMAILREPITE_`) se actualiza automáticamente al nuevo valor de Mail

#### Scenario: La validación de coincidencia entre Mail y Repita Mail sigue vigente
- **WHEN** el usuario intenta guardar el formulario (`BTNGUARDAR_CLICK` → `validar()`)
- **THEN** el sistema sigue exigiendo que Mail y Repita Mail coincidan antes de permitir guardar,
  sin cambios respecto de la validación actual

#### Scenario: Repita Mail sigue siendo editable manualmente
- **WHEN** el usuario escribe directamente en Repita Mail (`EMAILREPITE_`) después de que se
  sincronizó con Mail
- **THEN** el sistema permite la edición manual (el control no queda deshabilitado)
