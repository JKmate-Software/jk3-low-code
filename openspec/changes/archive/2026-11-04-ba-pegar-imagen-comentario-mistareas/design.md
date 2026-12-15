## Context

El modal de adjuntos (`#modal-adjuntar-archivos-tarea`) y su mecanismo de staging ya existen y están
resueltos por `misTareas/modal-adjuntos-detalle-tarea`: el input de archivo `#INPUT_ADJ` dispara
`agregarArchivoDesdeAdjunto(input)`, que valida extensión, convierte a base64 y agrega una fila a la
grilla `CONTROL_FORM_17042422` (ver `eventos/170421183-FORM_SCRIPTS.js:2573-2616`). Este change solo
agrega un disparador adicional (pegado de imagen) que entra a ese mismo mecanismo — no toca el modal,
la grilla ni el envío (`BUTTON_ENVIAR`).

`#textarea-comentario` es parte del DOM estático de `#modal-detalle-tarea` (no se recrea
dinámicamente), por lo que un listener delegado desde `document` es seguro sin depender del momento
en que el modal se abre.

Ver `proposal.md` - Why para la motivación.

## Goals / Non-Goals

**Goals:**
- Detectar una imagen pegada en `#textarea-comentario` y precargarla como adjunto sin intervención
  manual del usuario.
- Reutilizar `agregarArchivoDesdeAdjunto` tal cual, sin bifurcar su lógica de validación/conversión.

**Non-Goals:**
- No se modifica el flujo de carga manual (`#INPUT_ADJ`/`#BTN_AGREGAR_AD`).
- No se agrega soporte para pegar más de una imagen por evento (ver spec: solo la primera).
- No se agregan validaciones de tamaño/tipo nuevas más allá de las que ya aplica
  `agregarArchivoDesdeAdjunto`.

## Decisions

- **Dónde registrar el listener**: delegado vía `$(document).on('paste', '#textarea-comentario',
  handler)`, agregado en `FORM_ONLOAD` (mismo patrón que otros bindings globales del formulario) en
  vez de un atributo inline en el control — evita depender de que el control ya exista en el DOM al
  momento de bindear y es consistente con cómo se registran otros handlers delegados del formulario.
- **Cómo extraer la imagen del portapapeles**: leer `event.originalEvent.clipboardData.items`,
  iterar buscando el primer `item.type` que empiece con `image/`, y obtener el `File` con
  `item.getAsFile()`. Si no se encuentra ningún item de imagen, no hacer `preventDefault()` y dejar
  que el pegado de texto ocurra normalmente (cumple el requirement de no alterar el pegado de texto).
- **Cómo reutilizar `agregarArchivoDesdeAdjunto`**: esa función recibe un `input` y lee `input.files`
  (un `FileList`/array de `File`). Se la invoca pasando un objeto plano `{ files: [file] }` en vez de
  refactorizarla para aceptar un array de `File` directamente — mantiene sin cambios la firma y el
  comportamiento ya cubierto por `misTareas/modal-adjuntos-detalle-tarea`, y es el mismo patrón que
  ya usa el código existente al tratar `input.files` como iterable antes de converger en
  `Array.from(...)`.
- **Abrir el modal**: reusar la misma línea que ya usa `BUTTON_ADJ_ARCHIVOS_CLICK`
  (`$("#modal-adjuntar-archivos-tarea").show()`), llamada antes de invocar
  `agregarArchivoDesdeAdjunto`, para que el usuario vea la imagen aparecer ya en la grilla dentro del
  modal recién abierto.

## Risks / Trade-offs

- [`clipboardData.items` no está soportado igual en todos los navegadores/SO (comportamiento de
  pegado de imágenes varía entre Chrome/Firefox/Edge)] → Mitigación: si `clipboardData` o `items` no
  existen, el handler no hace nada (no `preventDefault`), degradando a pegado de texto normal sin
  romper el textarea.
- [Pegar una imagen muy grande genera un base64 pesado en memoria, igual que ya ocurre con la carga
  manual] → Mitigación: ninguna nueva — mismo límite/comportamiento que ya acepta
  `agregarArchivoDesdeAdjunto` para la carga manual (fuera de alcance de este change).
