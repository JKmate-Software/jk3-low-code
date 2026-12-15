# avatar-iniciales-pendientes-responsable Specification

## Purpose

Da identidad visual legible a cada responsable en la sección "Pendientes por responsable" del
dashboard interno, mostrando sus iniciales sobre su color de perfil en vez de un punto de color
sin información.

## Requirements

### Requirement: Avatar circular con iniciales por responsable
En `abm/dashboardTicketsInterno`, la función `pendientesPorResponsable(datos)` (evento
`eventos/170421174-FORM_SCRIPTS.js`) SHALL renderizar, para cada fila de la sección "Pendientes
por responsable", un avatar circular invocando `construirAvatarUsuario(1, fondo, RESPONSABLE)`
(componente compartido de la Plantilla "Portal de Tickets"), pasando como `fondo` la foto de
perfil del responsable (nuevo campo de salida `FOTO_USUARIO` de `PROC_GET_PEND_X_RESP`) cuando no
sea nulo/vacío, o `item.COLOR_PERFIL_JK` en caso contrario. **Decisión explícita del
desarrollador al implementar:** se reemplazó la función local `getIniciales(nombre)` (que
distinguía el caso "sin asignar" devolviendo `"-"`) por `construirAvatarUsuario` sin ese caso
especial, por consistencia con el resto del sistema -- un responsable "sin asignar" ahora muestra
iniciales genéricas en vez de `"-"`.

#### Scenario: Responsable con foto de perfil cargada
- **WHEN** `pendientesPorResponsable(datos)` procesa un `item` con `FOTO_USUARIO` no nulo/no vacío
- **THEN** la fila muestra el avatar circular con la imagen de `FOTO_USUARIO`, no el círculo de
  color + iniciales

#### Scenario: Responsable con nombre y color definidos
- **WHEN** `pendientesPorResponsable(datos)` procesa un `item` con `FOTO_USUARIO` nulo/vacío,
  `RESPONSABLE = "Juan Perez"` y `COLOR_PERFIL_JK = "#FF5722"`
- **THEN** la fila muestra un avatar circular con fondo `#FF5722` y las iniciales `"JP"` en texto
  blanco y negrita (vía `construirAvatarUsuario`)

#### Scenario: Responsable sin color de perfil
- **WHEN** `pendientesPorResponsable(datos)` procesa un `item` con `FOTO_USUARIO` y
  `COLOR_PERFIL_JK` nulos o vacíos
- **THEN** el avatar circular usa `#3B82F6` como color de fondo (default de `construirAvatarUsuario`)
