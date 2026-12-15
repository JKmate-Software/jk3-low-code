# campos-obligatorios-modal-tarea Specification

## Purpose

Define qué campos son obligatorios para guardar una tarea desde el modal `modal-agregar-tarea`
(crear/editar) del formulario `misTareas`, y el estilo visual del asterisco que marca esos campos.

## Requirements

### Requirement: Campos obligatorios mínimos del modal de tarea
El sistema SHALL impedir el guardado de una tarea desde `modal-agregar-tarea` (evento
`CONTROL_FORM_170422472_CLICK`, botón "Guardar") únicamente cuando falte alguno de estos campos:
`txtNombreAEA` (Nombre), `descripcionAEA` (Descripción), `selDesAEA` (Desarrollador) o
`selTipoAEA` (Tipo tarea). Ningún otro campo del modal SHALL bloquear el guardado por estar vacío.

#### Scenario: Falta un campo obligatorio
- **WHEN** el usuario hace click en "Guardar" (`CONTROL_FORM_170422472_CLICK`) sin completar
  `txtNombreAEA`, `descripcionAEA`, `selDesAEA` o `selTipoAEA`
- **THEN** el modal bloquea el guardado y muestra el aviso de validación correspondiente (como ya
  sucede hoy)

#### Scenario: Campos antes obligatorios ahora vacíos
- **WHEN** el usuario completa solo `txtNombreAEA`, `descripcionAEA`, `selDesAEA` y `selTipoAEA`,
  dejando vacíos `selPrioridadAEA` (Prioridad), `selDesResAEA` (Responsable),
  `horasEstimadasAEA` (Horas estimadas), `fechaCompromisoAEA` (Fecha de compromiso),
  `selEmpresaAEA` (Empresa) y el ticket asociado (`txtAsignarTicket`/`grillaAsigTickets`)
- **THEN** el modal guarda la tarea sin error de validación

#### Scenario: Aplica igual al editar una tarea existente
- **WHEN** el usuario abre `modal-agregar-tarea` para editar una tarea ya existente y hace click
  en "Guardar" dejando vacíos los campos que dejaron de ser obligatorios
- **THEN** el modal guarda los cambios sin error de validación

### Requirement: Asterisco de campo obligatorio en rojo
El label de cada campo obligatorio (`txtNombreAEA`, `descripcionAEA`, `selDesAEA`, `selTipoAEA`)
en `modal-agregar-tarea` SHALL mostrar el asterisco (*) en color rojo. Los campos que dejan de ser
obligatorios (`selPrioridadAEA`, `selDesResAEA`, `horasEstimadasAEA`) SHALL dejar de mostrar el
asterisco en su label.

#### Scenario: Asterisco visible en rojo en campo obligatorio
- **WHEN** se visualiza el label de `txtNombreAEA`, `descripcionAEA`, `selDesAEA` o `selTipoAEA`
  en `modal-agregar-tarea`
- **THEN** el asterisco (*) se renderiza en color rojo, distinguible del resto del texto del label

#### Scenario: Campo ya no obligatorio sin asterisco
- **WHEN** se visualiza el label de `selPrioridadAEA`, `selDesResAEA` o `horasEstimadasAEA` en
  `modal-agregar-tarea`
- **THEN** el label ya no muestra el asterisco (*)
