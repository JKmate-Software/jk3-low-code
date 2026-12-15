# avatar-foto-perfil-combo-desarrollador Specification

> **NO APLICA (auditado al implementar).** `COMBO_DESARROLLADOR` es un `<select>` nativo (`SELECT
> AJAX`) poblado por `DATASET` directo a `PROC_GET_DESARROLLADORES`, sin JS de renderizado propio --
> un `<option>` HTML no puede mostrar imagen. Confirmado con el desarrollador, esta capability se
> descarta sin cambio de código asociado (mismo caso que `misTareas/avatar-foto-perfil-tareas`,
> requisito de combo).

## Purpose

Mostrar la foto de perfil real del desarrollador, en vez de solo color + iniciales, en el combo
`COMBO_DESARROLLADOR` de `abm/dashboardDetallexDesarrollador`.

## Requirements

### Requirement: Avatar con foto de perfil en el combo de desarrollador
El control `COMBO_DESARROLLADOR` de `abm/dashboardDetallexDesarrollador`, al pintar cada
desarrollador devuelto por `PROC_GET_DESARROLLADORES` (nuevo campo de salida `FOTO_USUARIO`),
SHALL invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea
nulo/vacío, y SHALL caer a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Desarrollador del combo con foto de perfil cargada
- **WHEN** `PROC_GET_DESARROLLADORES` devuelve un desarrollador con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar mostrado para ese desarrollador en `COMBO_DESARROLLADOR` muestra la imagen, no
  el círculo de color + iniciales
