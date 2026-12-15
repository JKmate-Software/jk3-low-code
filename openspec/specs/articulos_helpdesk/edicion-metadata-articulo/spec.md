# edicion-metadata-articulo Specification

## Purpose

Definir que el ABM `articulosHelpdesk` edita únicamente los metadatos del artículo, una vez que el
contenido y el estado de publicación pasan a vivir versionados fuera del header
`ARTICULOS_HELPDESK`.

## Requirements

### Requirement: El header del ABM edita solo metadata
El formulario `articulosHelpdesk` SHALL exponer para edición únicamente los campos de metadata del
artículo (`TITULO`, `SLUG`, categoría, audiencia, `URL_VIDEO`, proceso asociado) y SHALL no incluir
ningún control para editar contenido enriquecido ni campo de estado de publicación en el header.

#### Scenario: Abrir un artículo existente no intenta bindear campos removidos
- **WHEN** un usuario abre en el ABM un registro de `ARTICULOS_HELPDESK` existente (creado antes de
  este cambio)
- **THEN** el formulario carga sin error y no intenta leer ni mostrar `CONTENIDO` ni `ESTADO` del
  header

#### Scenario: No hay editor de contenido enriquecido en el formulario
- **WHEN** se abre el ABM `articulosHelpdesk` (alta o edición)
- **THEN** no aparece ningún control de edición de contenido tipo Editor.js (bloques, imágenes) en
  el formulario

### Requirement: Sin mecanismo de carga de imágenes fuera de las librerías del sistema
El formulario `articulosHelpdesk` SHALL no incluir ningún mecanismo de carga de archivos que llame
directamente a una URL de servicio sin pasar por `WebapiJKMT`/`WebserviceJKMT`, ni ningún diálogo
nativo (`alert`/`confirm`/`prompt`) remanente de la herramienta de imágenes que se retira junto con
el editor de contenido.

#### Scenario: No queda lógica de upload directo tras retirar el editor
- **WHEN** se revisa el código del formulario `articulosHelpdesk` después de este cambio
- **THEN** no existe ninguna llamada a `$.ajax`/`fetch`/`XMLHttpRequest` hacia el servicio de
  archivos, ni ningún `alert()`/`confirm()`/`prompt()` nativo asociado a la carga de imágenes
