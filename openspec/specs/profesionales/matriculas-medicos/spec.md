# matriculas-medicos Specification

## Purpose

Permite cargar, consultar, modificar y dar de baja las matrículas médicas (`MATRICULAS_MEDICOS`)
de un profesional desde su propia ficha en `abm/profesionales`, cubriendo el hecho de que un mismo
profesional puede tener varias matrículas (nacional, provincial, por especialidad).

## Requirements

### Requirement: Listado de matrículas del profesional seleccionado
Al seleccionar un profesional en el control `profesionales` de `abm/profesionales`, el sistema
SHALL cargar en la grilla `grillaMatriculasMedicas` todas las filas de `MATRICULAS_MEDICOS` cuyo
`COD_MEDICO` sea el `COD_PROVEEDOR` del profesional seleccionado, mostrando Matrícula, Tipo,
Provincia y Especialidad.

#### Scenario: Selección de profesional carga sus matrículas
- **WHEN** el usuario selecciona un profesional en `PROFESIONALES_ONSELECTITEM`
- **THEN** la grilla `grillaMatriculasMedicas` se recarga vía el webservice
  `PROC_GET_MATRICULAS_MEDICO` filtrando por `COD_MEDICO` = profesional seleccionado

#### Scenario: Ningún profesional seleccionado limpia la grilla
- **WHEN** se deselecciona el profesional (mismo flujo que hoy limpia el resto de la ficha)
- **THEN** la grilla `grillaMatriculasMedicas` queda vacía

### Requirement: Alta de matrícula
El sistema SHALL permitir dar de alta una matrícula nueva para el profesional actualmente
seleccionado, exigiendo Matrícula y Tipo, con Provincia y Especialidad opcionales.

#### Scenario: Alta exitosa
- **WHEN** el usuario completa el modal de matrícula (botón `btnAgregarMatricula`) con Matrícula y
  Tipo válidos y confirma
- **THEN** se invoca el webservice `PROC_INS_MATRICULA_MEDICO` con `COD_MEDICO` del profesional
  seleccionado y la grilla `grillaMatriculasMedicas` se refresca mostrando la nueva fila

#### Scenario: Alta sin profesional seleccionado
- **WHEN** el usuario presiona `btnAgregarMatricula` sin tener un profesional seleccionado
- **THEN** el sistema SHALL bloquear la acción y mostrar un aviso pidiendo seleccionar un
  profesional primero

### Requirement: Modificación de matrícula
El sistema SHALL permitir modificar Matrícula, Tipo, Provincia y Especialidad de una matrícula
existente del profesional seleccionado.

#### Scenario: Modificación exitosa
- **WHEN** el usuario selecciona una fila de `grillaMatriculasMedicas`, presiona
  `btnModificarMatricula`, edita los datos en el modal y confirma
- **THEN** se invoca el webservice `PROC_UPD_MATRICULA_MEDICO` con `COD_MATRICULA_MEDICO` de la fila y
  la grilla se refresca reflejando los cambios

### Requirement: Baja de matrícula
El sistema SHALL permitir eliminar una matrícula del profesional seleccionado, pidiendo
confirmación explícita antes de ejecutar la baja — protege contra un click accidental sobre
`btnEliminarMatricula`.

#### Scenario: Baja exitosa
- **WHEN** el usuario selecciona una fila de `grillaMatriculasMedicas`, presiona
  `btnEliminarMatricula` y confirma el diálogo de confirmación (`BSConfirm`)
- **THEN** se invoca el webservice `PROC_DEL_MATRICULA_MEDICO` con `COD_MATRICULA_MEDICO` de la
  fila y la fila desaparece de la grilla tras el refresco

#### Scenario: Baja cancelada
- **WHEN** el usuario selecciona una fila, presiona `btnEliminarMatricula`, pero cancela el
  diálogo de confirmación
- **THEN** no se invoca ningún webservice y la fila permanece sin cambios en la grilla

### Requirement: Repetición de tipo y provincia permitida
El sistema SHALL permitir que un mismo profesional tenga más de una matrícula con el mismo Tipo y
la misma Provincia — no hay validación ni constraint de unicidad sobre esa combinación.

#### Scenario: Alta de matrícula con tipo y provincia ya existentes para el profesional
- **WHEN** el profesional seleccionado ya tiene una matrícula con un Tipo y Provincia dados, y el
  usuario da de alta otra matrícula con el mismo Tipo y la misma Provincia
- **THEN** el alta se completa sin error de duplicado
