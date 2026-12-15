# dropzone-input-file-reutilizable Specification

## Purpose

Da a cualquier formulario que use la Plantilla JK3 "Portal de Tickets" una clase CSS reutilizable
para estilizar un `<input type="file">` nativo como un dropzone moderno (ícono, textos, botón
"Buscar archivos"), sin duplicar ese CSS en cada formulario que lo necesite.

## Requirements

### Requirement: Clase CSS reutilizable de dropzone en la Plantilla
`plantilla.css` de la Plantilla JK3 "Portal de Tickets" SHALL definir una clase CSS reutilizable
(no acoplada a ningún formulario puntual) que, aplicada a un `<input type="file">` real (nativo, sin
reemplazarlo por otro elemento), lo presenta visualmente como un dropzone: ícono de nube/upload,
texto principal "Elegí un archivo o arrastralo y soltalo aquí", subtexto de formatos permitidos
configurable por el formulario consumidor, y un botón "Buscar archivos", con borde punteado
redondeado y fondo gris claro, todo centrado. La clase SHALL poder aplicarse a cualquier
`<input type="file">` del sistema que use esta plantilla sin requerir markup o selectores
específicos de un formulario.

#### Scenario: Formulario aplica la clase a su input file
- **WHEN** un formulario que usa la Plantilla "Portal de Tickets" agrega la clase del dropzone a su
  `<input type="file">`
- **THEN** ese input se renderiza con el estilo dropzone (ícono, textos, botón "Buscar archivos",
  borde punteado, fondo gris claro) sin necesidad de CSS adicional propio del formulario

#### Scenario: El input sigue siendo un input file nativo
- **WHEN** se inspecciona el DOM de un `<input type="file">` con la clase del dropzone aplicada
- **THEN** sigue siendo un elemento `<input type="file">` real (no un `<div>` ni otro componente
  simulando drag & drop)
