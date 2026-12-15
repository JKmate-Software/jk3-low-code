## Context

Los tres formularios (`misTareas`, `detalleTicket`, `detalleTicketInterno`) implementan el mismo
patrón por separado, cada uno con su propio `manejarPasteComentario` en su
`eventos/<id>-FORM_SCRIPTS.js`:

```js
function manejarPasteComentario(event) {
  // ... detecta itemImagen en clipboardData.items ...
  $("#modal-adjuntar-archivos[-tarea]").insertAfter(...);  // solo en misTareas
  $("#modal-adjuntar-archivos[-tarea]").show();            // <- esto es lo que hay que quitar
  agregarArchivoDesdeAdjunto({ files: [itemImagen.getAsFile()] });
}
```

`agregarArchivoDesdeAdjunto` ya hace todo el trabajo de precarga (valida extensión, convierte a
base64, agrega la fila a la grilla de adjuntos vía `FuncionesGrillas.agregarFila`) sin depender de
que el modal esté visible. No hay ningún otro código que dependa de que el modal se abra como
efecto colateral del pegado -- es pura UX heredada de cuando no existía la función de pegado y el
usuario abría el modal a mano.

No hay ninguna capability/spec compartida entre los tres formularios (cada `pegar-imagen-
portapapeles-comentario` es una copia independiente por formulario) ni ningún archivo de JS
compartido entre ellos -- el cambio se aplica tres veces, una por formulario, siguiendo el patrón
ya existente en cada uno.

Ver proposal.md - Why/What Changes para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Que pegar una imagen agregue el adjunto sin abrir el modal, en los tres formularios.
- Que pegar una imagen con nombre duplicado muestre una confirmación antes de agregarla.

**Non-Goals:**
- No se toca el flujo de carga manual de archivos (`#INPUT_ADJ`/drag&drop) ni sus alertas de
  extensión inválida -- solo el camino de pegado por portapapeles.
- No se unifica el código duplicado entre los tres formularios en un helper compartido -- cada
  formulario mantiene su copia independiente, igual que el resto del código de
  `manejarPasteComentario` hoy.
- No se agrega persistencia ni endpoint nuevo para el chequeo de duplicados -- la comparación es
  contra lo que ya está cargado en la grilla de adjuntos de la sesión actual, no contra adjuntos
  históricos ya guardados en tickets/tareas anteriores.

## Decisions

### No abrir el modal: quitar el `.show()` (y, en misTareas, el `insertAfter`)

`agregarArchivoDesdeAdjunto` no depende de que el modal esté visible para agregar la fila a la
grilla -- basta con eliminar la línea `$("#modal-adjuntar-archivos[-tarea]").show()` de
`manejarPasteComentario` en los tres formularios. En `misTareas`, el `insertAfter` existente
(comentario `zindex-modales-detalle-tarea`) solo reposiciona el modal en el DOM antes de mostrarlo
-- sin `.show()` no hace falta reposicionarlo, así que también se quita para no dejar código muerto
(se comenta con fecha + autor, no se borra, según convención del repo).

Alternativa descartada: dejar `.show()` pero ocultar el modal con CSS -- se descarta porque
mostrar y ocultar en el mismo tick es más frágil (puede generar un parpadeo visible) que
simplemente no mostrarlo.

### Chequeo de nombre duplicado: comparar `archivo.name` contra las filas ya cargadas en la grilla vía `FuncionesGrillas.data`

Antes de llamar a `agregarArchivoDesdeAdjunto`, `manejarPasteComentario` consulta las filas actuales
de la grilla de adjuntos del formulario (`CONTROL_FORM_17042422` en misTareas,
`CONTROL_FORM_1704290` en detalleTicket, `CONTROL_FORM_17042289` en detalleTicketInterno) vía
`FuncionesGrillas.data(<idGrilla>).filas` y compara el nombre original del archivo pegado
(`itemImagen.getAsFile().name`) contra el nombre original de cada fila ya cargada:

- En `misTareas` la fila ya guarda el nombre original sin procesar en la columna `NOMBRE_REAL` --
  se compara directo contra esa columna.
- En `detalleTicket` y `detalleTicketInterno` la grilla no tiene una columna de nombre "crudo"
  (`NOMBRE` guarda el HTML ya armado por `construirNombreAdjunto`, y `RUTA` lleva un prefijo
  `Date.now()_`) -- se agrega una columna oculta `NOMBRE_REAL` a esas dos grillas en la misma llamada
  a `FuncionesGrillas.agregarFila` (ya se guarda `archivo.name` ahí, igual que hace `misTareas` hoy),
  para poder comparar nombres de forma consistente sin parsear HTML ni el prefijo de timestamp de
  `RUTA`. Es un dato interno de UI de sesión, no una columna real de grilla JK3 persistida en BD --
  no requiere tool MCP de columnas.

Alternativa descartada: derivar el nombre original parseando `RUTA` (quitar el prefijo
`Date.now()_` y des-sanitizar) -- se descarta porque `generarRutaAdjunto` sanitiza el nombre
(reemplaza espacios y caracteres no alfanuméricos), por lo que no es reversible 1:1 al nombre
original mostrado al usuario; comparar contra el nombre crudo ya guardado es más simple y
confiable.

### Modal de confirmación: reusar `BSConfirm` global (`site.js`), no `confirm()` nativo ni un modal nuevo por formulario

Corrección en vivo durante la implementación: los tres formularios ya tienen disponible
`BSConfirm(mensaje, onconfirm, oncancel)`, un modal de confirmación bootstrap **global** definido en
`site.js` (cargado en todo formulario de la plataforma) y ya usado en varios lugares del repo para
confirmaciones del tipo "¿Seguro desea...?" en vez de `confirm()` nativo. El propio
`170421183-FORM_SCRIPTS.js` ya lo menciona en un comentario ("el modal global de BSAlert/BSConfirm
de site.js"), confirmando que está disponible en el contexto de estos formularios.

En vez de construir un modal bootstrap nuevo por formulario (la decisión original de este
documento, descartada ahora), se usa `BSConfirm`:

```js
BSConfirm(`Ya hay un archivo adjunto con el nombre "${archivo.name}". ¿Desea subirla igualmente?`,
  function () { agregarArchivoDesdeAdjunto({ files: [archivo] }); }
  // sin oncancel: cancelar no hace nada, que es el default de BSConfirm
);
```

Se descarta igual `confirm()` nativo del navegador por la misma razón que antes (consistencia con
el resto del IDE JK3), pero también se descarta agregar un modal bootstrap nuevo por formulario:
sería duplicar un mecanismo que ya existe de forma global y ya es el patrón establecido en el repo
para este tipo de confirmación -- no hace falta una instancia propia por formulario.

## Risks / Trade-offs

- [Duplicar la misma lógica de chequeo de nombre en tres `FORM_SCRIPTS.js` distintos, sin un
  helper compartido] → Mitigación: es el mismo patrón que ya sigue hoy el resto de
  `manejarPasteComentario`/`agregarArchivoDesdeAdjunto` en estos tres formularios (sin código JS
  compartido entre formularios en este repo) -- no se introduce una abstracción nueva que no
  encaje con la organización existente del código.
- [Agregar una columna `NOMBRE_REAL` oculta a grillas que no la tenían] → Mitigación: es solo un
  campo adicional en el objeto de datos de la fila (`FuncionesGrillas.agregarFila`), no una
  columna visible nueva ni un cambio de esquema de BD -- no afecta lo que el usuario ve ni lo que
  se envía al guardar.

## Open Questions

(ninguna)
