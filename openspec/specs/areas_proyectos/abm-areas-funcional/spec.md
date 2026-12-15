# abm-areas-funcional Specification

## Purpose

Garantizar que el formulario `abm/areas_proyectos` (`COD_PROCESO_SISTEMA 1111111525`) permita dar de
alta, editar y buscar registros de `AREAS_PROYECTOS` de forma correcta, al mismo nivel funcional que
los demás ABM del módulo de proyectos.

## Requirements

### Requirement: Apertura del formulario sin errores
El sistema SHALL abrir `abm/areas_proyectos` sin errores de JavaScript ni de carga de datos,
mostrando el control `CONTROL_FORM_5463` (campo `NOMBRE_AREA`) listo para completar.

#### Scenario: Apertura directa del ABM
- **WHEN** un usuario abre el formulario `abm/areas_proyectos`
- **THEN** el formulario carga sin errores en consola ni mensajes de error visibles, y el campo
  `NOMBRE_AREA` queda disponible para edición

### Requirement: Alta de un área nueva
El sistema SHALL permitir crear un registro en `AREAS_PROYECTOS` completando `NOMBRE_AREA` desde
`abm/areas_proyectos`, asignando `COD_AREA` automáticamente vía el trigger `CRE_AREAS_PROYECTOS` (sin
ingreso manual de esa clave).

#### Scenario: Alta exitosa
- **WHEN** el usuario completa `NOMBRE_AREA` y confirma el guardado en modo alta
- **THEN** se inserta un nuevo registro en `AREAS_PROYECTOS` con un `COD_AREA` generado
  automáticamente, y el formulario confirma el guardado sin errores

#### Scenario: Validación de nombre de área obligatorio
- **WHEN** el usuario intenta guardar un alta dejando `NOMBRE_AREA` vacío
- **THEN** el formulario bloquea el guardado y muestra un mensaje de validación indicando que
  `NOMBRE_AREA` es obligatorio

### Requirement: Edición de un área existente
El sistema SHALL permitir modificar `NOMBRE_AREA` de un registro ya existente de `AREAS_PROYECTOS`
sin alterar su `COD_AREA`.

#### Scenario: Edición exitosa
- **WHEN** el usuario selecciona un área existente, modifica `NOMBRE_AREA` y confirma el guardado
- **THEN** el registro se actualiza en `AREAS_PROYECTOS` conservando el mismo `COD_AREA`, y el
  formulario confirma el guardado sin errores

### Requirement: Búsqueda de áreas
El sistema SHALL permitir buscar registros de `AREAS_PROYECTOS` por `NOMBRE_AREA` desde
`abm/areas_proyectos` y devolver los resultados que coincidan.

#### Scenario: Búsqueda con resultados
- **WHEN** el usuario busca un área por un texto que coincide con `NOMBRE_AREA` de registros
  existentes
- **THEN** el listado muestra únicamente los registros de `AREAS_PROYECTOS` cuyo `NOMBRE_AREA`
  coincide con la búsqueda

#### Scenario: Búsqueda sin resultados
- **WHEN** el usuario busca un área por un texto que no coincide con ningún `NOMBRE_AREA` existente
- **THEN** el listado se muestra vacío, sin errores en el formulario

### Requirement: Compatibilidad con consumidores existentes de AREAS_PROYECTOS
El sistema SHALL preservar sin cambios los campos `COD_AREA` y `NOMBRE_AREA` de `AREAS_PROYECTOS`
tal como los consume hoy el formulario `abm/administrador_proyectos` (`1002011598`) en su control
`select_area` y en la columna `COD_AREA_PROYECTO` de `GRILLA_TAREAS`.

#### Scenario: El select de área en administrador_proyectos sigue funcionando
- **WHEN** se crea o edita un área desde `abm/areas_proyectos`
- **THEN** el combo `select_area` y la columna `COD_AREA_PROYECTO` de `GRILLA_TAREAS` en
  `abm/administrador_proyectos` siguen listando correctamente todas las áreas por `NOMBRE_AREA` con
  clave `COD_AREA`
