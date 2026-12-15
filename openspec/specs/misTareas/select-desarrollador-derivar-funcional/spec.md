# select-desarrollador-derivar-funcional Specification

## Purpose

Garantiza que el select de desarrollador del modal "Derivar tarea" de `misTareas` efectivamente
carga y permite elegir un desarrollador destino, habilitando la derivación de tareas entre
desarrolladores.

## Requirements

### Requirement: Carga de desarrolladores en el select de derivación
El control `#selDesDerivar` (`170422493`) del modal `#modal-derivar` (`170422490`) SHALL usar como
`DATASET` `SELECT * FROM PROC_GET_DESARROLLADORES` (sin parámetros), de forma que al abrir el modal
el select se puebla con la lista de desarrolladores devuelta por `PROC_GET_DESARROLLADORES` y
permite seleccionar uno mediante `CAMPO_CLAVE_DATASET=COD_DESARROLLADOR` /
`CAMPO_DESC_DATASET=NOMBRE`.

#### Scenario: Abrir el modal Derivar tarea muestra los desarrolladores disponibles
- **WHEN** el usuario hace click en el botón `#CONTROL_FORM_17042393` ("Derivar a otro
  desarrollador") desde el detalle de una tarea
- **THEN** el select `#selDesDerivar` dentro de `#modal-derivar` lista los desarrolladores
  devueltos por `PROC_GET_DESARROLLADORES` y permite seleccionar uno

#### Scenario: Seleccionar un desarrollador para derivar
- **WHEN** el usuario abre `#modal-derivar` y elige un desarrollador en `#selDesDerivar`
- **THEN** el valor seleccionado corresponde al `COD_DESARROLLADOR` de ese desarrollador, quedando
  disponible para que `#BTN_DERIVAR` (`170422497`) ejecute la derivación
