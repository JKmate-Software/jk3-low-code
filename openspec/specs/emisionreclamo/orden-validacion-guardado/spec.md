# orden-validacion-guardado Specification

## Purpose

Define el orden en que `validarparamentrada()` del formulario emisionreclamo valida los campos obligatorios y evalúa el adjunto pendiente al presionar "Guardar", para que el usuario vea primero los errores de campos faltantes.

## Requirements

### Requirement: Validación de campos obligatorios antes del adjunto pendiente
Al presionar "Guardar" en el formulario `170421171-emisionreclamo`, la función `validarparamentrada()` SHALL validar, en este orden, título, descripción, categoría de mensaje, cliente, usuario y tipo de sistema, y SHALL evaluar `hayAdjuntoPendiente()` únicamente después de que todos esos campos sean válidos.

#### Scenario: Falta un campo obligatorio y hay adjunto sin agregar
- **WHEN** el usuario presiona "Guardar" sin completar el título (u otro campo obligatorio anterior al chequeo de adjunto) pero con un archivo cargado en el input sin agregar mediante el botón "Agregar"
- **THEN** `validarparamentrada()` muestra el error del campo obligatorio faltante y el modal `#modal-adjunto-pendiente` no se abre en ese momento

#### Scenario: Todos los campos obligatorios completos y hay adjunto sin agregar
- **WHEN** el usuario presiona "Guardar" con título, descripción, categoría, cliente, usuario y tipo de sistema completos, y con un archivo cargado en el input sin agregar
- **THEN** `validarparamentrada()` abre el modal `#modal-adjunto-pendiente` para confirmar qué hacer con el adjunto

#### Scenario: Todos los campos obligatorios completos y sin adjunto pendiente
- **WHEN** el usuario presiona "Guardar" con todos los campos obligatorios completos y sin ningún archivo cargado en el input sin agregar
- **THEN** el reclamo se guarda normalmente, sin abrir el modal `#modal-adjunto-pendiente` y sin mostrar errores de validación
