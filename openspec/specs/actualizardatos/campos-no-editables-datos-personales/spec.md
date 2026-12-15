# campos-no-editables-datos-personales Specification

## Purpose

Asegura que los campos del panel de datos personales de `abm/actualizardatos` que el formulario
trata como no editables se muestren como texto estático en vez de como inputs deshabilitados por
JS, evitando la inconsistencia visual/funcional de un input que parece editable pero no lo es.

## Requirements

### Requirement: Nombre, Dirección, Nro. Documento y Fecha de Nacimiento se muestran como texto no editable
El sistema DEBE mostrar los controles Nombre (`NOMBRE_`), Dirección (`DIRECCION_`), Nro. Documento
(`NRO_DOCUMENTO_`) y Fecha de Nacimiento (`FECHA_NACIMIENTO_`) de `abm/actualizardatos` como
controles de tipo STATIC (no editables por naturaleza), en vez de como inputs deshabilitados vía
`.prop("disabled", true)`. Sin el precompilador `PRJ_PROMED`, `NOMBRE_` DEBE quedar oculto y el
nombre DEBE editarse en las cuatro partes de la capability `actualizardatos/nombre-desagregado-paciente`.

#### Scenario: Los cuatro campos muestran su valor sin permitir edición
- **WHEN** se carga `abm/actualizardatos` y `CargarDatos()` completa los datos del cliente
- **THEN** Dirección, Nro. Documento y Fecha de Nacimiento, y también Nombre (`NOMBRE_`) cuando está
  `PRJ_PROMED`, muestran el valor cargado como
  texto no editable, y el usuario no puede modificarlos desde la interfaz

#### Scenario: El nombre no se muestra como STATIC sin PRJ_PROMED
- **WHEN** se carga `abm/actualizardatos` sin `PRJ_PROMED`
- **THEN** `NOMBRE_` no se ve, y en su lugar se ven los campos editables `NOMBRE_SOLO`,
  `NOMBRE_SOLO_DOS`, `APELLIDO_SOLO` y `APELLIDO_MATERNO_SOLO`

#### Scenario: El resto de los campos del panel sigue editable
- **WHEN** se carga `abm/actualizardatos`
- **THEN** Teléfono (`TELEFONO_`), Mail (`EMAIL_`) y Repita Mail (`EMAILREPITE_`) siguen siendo
  campos editables por el usuario, sin cambios respecto del comportamiento actual

#### Scenario: El fondo de los campos STATIC es transparente
- **WHEN** se renderizan Nombre, Dirección, Nro. Documento y Fecha de Nacimiento como STATIC
- **THEN** su fondo es transparente (igual al de la pantalla), sin el fondo que la plantilla
  aplica por defecto a un control de solo lectura
