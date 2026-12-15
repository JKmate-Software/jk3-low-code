## Purpose

Da identidad visual legible a cada responsable en la sección "Pendientes por responsable" del
dashboard interno, mostrando sus iniciales sobre su color de perfil en vez de un punto de color
sin información.

## ADDED Requirements

### Requirement: Avatar circular con iniciales por responsable
En `abm/dashboardTicketsInterno`, la función `pendientesPorResponsable(datos)` (evento
`eventos/170421174-FORM_SCRIPTS.js`) SHALL renderizar, para cada fila de la sección "Pendientes
por responsable", un avatar circular en lugar del punto de color de 10x10px, con fondo
`item.COLOR_PERFIL_JK` (o `#3B82F6` si `COLOR_PERFIL_JK` es nulo/vacío) y las iniciales del
responsable en texto blanco y negrita, calculadas por una función `getIniciales(nombre)` propia
de ese archivo.

#### Scenario: Responsable con nombre y color definidos
- **WHEN** `pendientesPorResponsable(datos)` procesa un `item` con `RESPONSABLE = "Juan Perez"` y
  `COLOR_PERFIL_JK = "#FF5722"`
- **THEN** la fila muestra un avatar circular con fondo `#FF5722` y las iniciales `"JP"` en texto
  blanco y negrita

#### Scenario: Responsable sin color de perfil
- **WHEN** `pendientesPorResponsable(datos)` procesa un `item` con `COLOR_PERFIL_JK` nulo o vacío
- **THEN** el avatar circular usa `#3B82F6` como color de fondo

#### Scenario: Nombre de una sola palabra
- **WHEN** `getIniciales(nombre)` recibe un nombre de una sola palabra (ej. `"Admin"`)
- **THEN** devuelve las primeras 2 letras del nombre en mayúscula (`"AD"`)

#### Scenario: Sin responsable asignado
- **WHEN** `getIniciales(nombre)` recibe un valor nulo/vacío o el texto "sin asignar"
- **THEN** devuelve `"-"` como iniciales
