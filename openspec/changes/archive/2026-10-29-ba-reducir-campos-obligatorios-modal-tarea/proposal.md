**Tarea JKmate:** #6500 -- Modal crear/editar tarea: reducir campos obligatorios y marcar (*) en rojo

## Why

El modal de "crear tarea" / "editar tarea" del formulario `misTareas` exige hoy completar más
campos de los necesarios para dar de alta una tarea válida, lo que fricciona la carga rápida.
Además, el asterisco (*) que marca los campos obligatorios no se distingue visualmente del resto
del texto del label.

## What Changes

- El modal de crear/editar tarea solo bloquea el guardado si falta Nombre, Descripción,
  Desarrollador o Tipo.
- El resto de los campos del modal (prioridad, horas estimadas, ticket asociado, empresa,
  desarrollador responsable, fecha compromiso, etc.) dejan de ser obligatorios para guardar.
- El asterisco (*) junto a los labels de Nombre, Descripción, Desarrollador y Tipo se muestra en
  color rojo.
- Los campos que dejan de ser obligatorios ya no muestran el asterisco (*).

## Capabilities

### New Capabilities
- `misTareas/campos-obligatorios-modal-tarea`: define qué campos son obligatorios en el modal de
  crear/editar tarea y el estilo visual del asterisco que los marca.

### Modified Capabilities
(ninguna — no hay spec existente sobre validación de campos obligatorios de este modal)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421183-misTareas` (modal de crear/editar tarea).
- **Tools MCP**: `modificar_control` sobre los controles de label/asterisco y sobre la
  configuración de validación de cada campo del modal; posible edición directa de eventos `.js`
  ya existentes (`eventos/`) que implementan la validación de guardado del modal, según lo que
  revele `obtener_estado_formulario`/`form.json` al implementar.
- **Base de datos**: sin cambios de esquema (DDL/INSERT) — el cambio es de validación de UI, no
  de datos.
- **Dependencias**: sin dependencias nuevas a declarar en `dependencias/dependencias.json`.
