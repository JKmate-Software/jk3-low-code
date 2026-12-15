# espaciado-panel-datos-personales Specification

## Purpose

Asegura que los controles del panel de datos personales de `abm/actualizardatos` tengan separación
visual lateral y superior consistente entre sí y contra el borde de la sección, sin alterar la
distribución de columnas actual.

## Requirements

### Requirement: Espaciado entre controles del panel de datos personales
El sistema DEBE renderizar espaciado lateral y superior entre los controles pintados dentro del
panel `CONTROL_FORM_10001708` de `abm/actualizardatos` (Primer Nombre, Segundo Nombre, Apellido
Paterno, Apellido Materno, Nro. Documento, Fecha de Nacimiento, Dirección, Teléfono, Mail, Repita
Mail y los botones Guardar/Cancelar). Sin el precompilador `PRJ_PROMED`, en pantallas medianas o más
anchas, los controles DEBEN distribuirse de a dos por fila (`col-md-6`) en este orden:
[`NOMBRE_SOLO`][`NOMBRE_SOLO_DOS`], [`APELLIDO_SOLO`][`APELLIDO_MATERNO_SOLO`],
[`NRO_DOCUMENTO_`][`FECHA_NACIMIENTO_`], [`DIRECCION_`][`TELEFONO_`] y [`EMAIL_`][`EMAILREPITE_`],
seguidos del botón Guardar.

#### Scenario: Los controles del panel no se ven pegados entre sí
- **WHEN** se renderiza `CONTROL_FORM_10001708` en `abm/actualizardatos`
- **THEN** cada control tiene separación lateral y superior visible respecto de los controles
  vecinos dentro del mismo panel

#### Scenario: Los controles de los costados no quedan pegados al borde del panel
- **WHEN** se renderiza `CONTROL_FORM_10001708` y algún control queda en el borde izquierdo o
  derecho de su fila (por ejemplo `NRO_DOCUMENTO_` o `EMAIL_`, ambos `col-md-6`)
- **THEN** ese control muestra separación real respecto del borde exterior del panel, no solo
  respecto de sus controles vecinos

#### Scenario: La distribución de columnas por fila no cambia
- **WHEN** se renderiza `CONTROL_FORM_10001708` sin `PRJ_PROMED` en una pantalla mediana o más ancha,
  y se compara contra la distribución fijada en este requisito, que ajustar el espaciado no debe alterar
- **THEN** cada fila tiene dos controles, en el orden [`NOMBRE_SOLO`][`NOMBRE_SOLO_DOS`],
  [`APELLIDO_SOLO`][`APELLIDO_MATERNO_SOLO`], [`NRO_DOCUMENTO_`][`FECHA_NACIMIENTO_`],
  [`DIRECCION_`][`TELEFONO_`] y [`EMAIL_`][`EMAILREPITE_`], sin filas con un solo control ni huecos,
  y el botón Guardar queda debajo de todos
