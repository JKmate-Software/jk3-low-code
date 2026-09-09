# espaciado-panel-datos-personales Specification

## Purpose

Asegura que los controles del panel de datos personales de `abm/actualizardatos` tengan separación
visual lateral y superior consistente entre sí y contra el borde de la sección, sin alterar la
distribución de columnas actual.

## Requirements

### Requirement: Espaciado entre controles del panel de datos personales
El sistema DEBE renderizar espaciado lateral y superior entre los controles pintados dentro del
panel `CONTROL_FORM_10001708` de `abm/actualizardatos` (Nombre, Fecha de Nacimiento, Dirección,
Nro. Documento, Teléfono, Mail, Repita Mail y los botones Guardar/Cancelar), sin reducir ni alterar
la cantidad de controles que entran por fila respecto de la distribución de columnas actual
(`col-md-8`/`col-md-4`/`col-md-12`/`col-md-6` según cada control).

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
- **WHEN** se compara la distribución de controles por fila antes y después del cambio de
  espaciado
- **THEN** siguen entrando la misma cantidad de controles por fila que hoy (`NOMBRE_` +
  `FECHA_NACIMIENTO_` en una fila, `DIRECCION_` sola, `NRO_DOCUMENTO_` + `TELEFONO_` en una fila,
  `EMAIL_` + `EMAILREPITE_` en una fila)
