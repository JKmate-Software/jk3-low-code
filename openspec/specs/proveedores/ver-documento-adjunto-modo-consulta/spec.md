# ver-documento-adjunto-modo-consulta Specification

## Purpose

Permite al usuario del ABM de Proveedores visualizar un archivo adjunto ya cargado en la
grilla de documentos, sin necesidad de pasar el formulario a modo Edición.

## Requirements

### Requirement: Ver documento habilitado en modo Consulta

En el ABM de Proveedores, pestaña Documentos, el ícono "Ver documento" (`#eye`) de cada fila
de `GRILLA_ESCANEOS` SHALL permanecer clickeable cuando el formulario está en modo
Consulta/Browse (`ABMForm.estado == 1`), ejecutando `verDocumento()` igual que en modo
Edición.

#### Scenario: Ver documento en modo Consulta

- **WHEN** el ABM de Proveedores está en modo Consulta/Browse y el usuario hace click en el
  ícono `#eye` de una fila de `GRILLA_ESCANEOS` que tiene un archivo adjunto
- **THEN** se ejecuta `verDocumento()` y se abre el archivo adjunto en una nueva pestaña

#### Scenario: Ver documento en modo Edición no cambia

- **WHEN** el ABM de Proveedores está en modo Edición y el usuario hace click en el ícono
  `#eye` de una fila de `GRILLA_ESCANEOS`
- **THEN** se ejecuta `verDocumento()` y se abre el archivo adjunto en una nueva pestaña,
  igual que antes de este cambio

### Requirement: Bloqueo de edición en modo Consulta se mantiene acotado

En modo Consulta/Browse, `GRILLA_ESCANEOS` SHALL seguir bloqueando la edición de celdas
(inputs/selects/textarea, incluyendo el combo de búsqueda "Tipo de documento") y el ícono
"Eliminar fila" (`#minus`) de cada fila, sin extender ese bloqueo al ícono "Ver documento"
(`#eye`).

#### Scenario: Eliminar fila sigue bloqueado en modo Consulta

- **WHEN** el ABM de Proveedores está en modo Consulta/Browse
- **THEN** el ícono `#minus` de cada fila de `GRILLA_ESCANEOS` no responde al click y las
  celdas editables de la fila (tipo documento, aprobado, observaciones) permanecen
  no editables

#### Scenario: Combo Tipo de documento bloqueado en modo Consulta

- **WHEN** el ABM de Proveedores está en modo Consulta/Browse
- **THEN** el botón desplegable del combo "Tipo de documento" de cada fila de
  `GRILLA_ESCANEOS` no responde al click y no abre el listado de opciones

#### Scenario: Combo Tipo de documento habilitado en modo Edición

- **WHEN** el ABM de Proveedores está en modo Edición
- **THEN** el botón desplegable del combo "Tipo de documento" de cada fila de
  `GRILLA_ESCANEOS` responde al click y abre el listado de opciones, igual que antes de
  este cambio

### Requirement: Aspecto visual del ícono Eliminar fila refleja su estado habilitado/bloqueado

El ícono "Eliminar fila" (`#minus`) de `GRILLA_ESCANEOS` SHALL mostrar un aspecto visualmente
atenuado (mismo tono que usa el sistema para un botón deshabilitado, ej. el botón "Cargar" en
modo Consulta) cuando está bloqueado en modo Consulta/Browse, y SHALL recuperar su color
normal en modo Edición, para que el usuario no lo perciba como activo cuando no lo está.

#### Scenario: Eliminar fila se ve atenuado en modo Consulta

- **WHEN** el ABM de Proveedores está en modo Consulta/Browse
- **THEN** el ícono `#minus` de cada fila de `GRILLA_ESCANEOS` se muestra con opacidad reducida
  (0.65), igual que un botón deshabilitado

#### Scenario: Eliminar fila recupera su color normal en modo Edición

- **WHEN** el ABM de Proveedores está en modo Edición
- **THEN** el ícono `#minus` de cada fila de `GRILLA_ESCANEOS` se muestra con su color/opacidad
  original (sin atenuar)
