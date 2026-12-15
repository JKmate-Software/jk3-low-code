## 1. abm/detalleTicket

- [x] 1.1 En `eventos/170421168-FORM_SCRIPTS.js`, reescribir `verAdjuntoEnGrilla` para construir un
      `Blob` a partir de `fila.BASE64` + el mime type de `obtenerMimeTypePorExtension`, abrir
      `URL.createObjectURL(blob)` con `window.open(...)` en vez de la URL `data:` actual, y verificar
      manualmente que al adjuntar una imagen y hacer click en "Ver" se abre una pestaña nueva con la
      imagen (sin error de navegación bloqueada en la consola del navegador).
- [x] 1.2 Confirmar que `borrarAdjuntoEnGrilla` no sufrió cambios y sigue eliminando la fila
      correspondiente de `CONTROL_FORM_1704290`.

## 2. abm/detalleTicketInterno

- [x] 2.1 En `eventos/170421176-FORM_SCRIPTS.js`, aplicar el mismo cambio que en 1.1 sobre
      `verAdjuntoEnGrilla` (grilla `CONTROL_FORM_17042289`) y verificar manualmente igual que en 1.1.
- [x] 2.2 Confirmar que `borrarAdjuntoEnGrilla` no sufrió cambios y sigue eliminando la fila
      correspondiente de `CONTROL_FORM_17042289`.

## 3. abm/misTareas

- [x] 3.1 En `eventos/170421183-FORM_SCRIPTS.js`, agregar la función `obtenerMimeTypePorExtension`
      (no existe en este archivo) portada tal cual de `detalleTicket`.
- [x] 3.2 En el mismo archivo, agregar la función `verAdjuntoEnGrilla` (no existe hoy — el botón
      "Ver" llama a una función inexistente), adaptada a la grilla `CONTROL_FORM_17042422` y usando
      el mecanismo `Blob`/`URL.createObjectURL` definido en el diseño (no la versión con `data:` URI
      de los otros dos formularios). Verificar manualmente que al adjuntar una imagen a una tarea y
      hacer click en "Ver" se abre una pestaña nueva con la imagen, sin error
      `verAdjuntoEnGrilla is not defined` en consola.
- [x] 3.3 Confirmar que `borrarAdjuntoEnGrilla` no sufrió cambios y sigue eliminando la fila
      correspondiente de `CONTROL_FORM_17042422`.

## 4. Compilación

- [x] 4.1 Como las tres modificaciones son edición directa de eventos ya existentes (sin cambios de
      controles/columnas de grilla, sin tools `crear_control`/`modificar_control`), igualmente correr
      `compilar_y_previsualizar` en cada uno de los tres formularios tras editar su `.js` y esperar
      `exitoso: true` antes de dar la tarea por terminada.

## 5. Testing

- [x] 5.1 Verificación manual (requiere confirmación del desarrollador, preferentemente con
      captura): en cada uno de los tres formularios (`detalleTicket`, `detalleTicketInterno`,
      `misTareas`), adjuntar una imagen a la grilla de adjuntos precargados, click en "Ver" y
      confirmar que se abre una pestaña nueva mostrando la imagen; click en "Borrar" y confirmar que
      la fila desaparece sin afectar las demás. Confirmado por el desarrollador el 2026-11-04 (sin
      captura adjunta).
- [ ] 5.2 Testing automatizado (Playwright): crear/actualizar
      `playwright/specs/detalleTicket.spec.js`, `playwright/specs/detalleTicketInterno.spec.js` y
      `playwright/specs/misTareas.spec.js` (crear el que falte) cubriendo: adjuntar una imagen a la
      grilla de adjuntos precargados, click en "Ver" y verificar que se abre una pestaña nueva con
      el `src`/contenido de la imagen esperada; click en "Borrar" y verificar que la fila se remueve
      de la grilla.
      **Bloqueada (2026-11-04):** se escribieron los specs (tests nuevos en los tres archivos,
      espiando `window.open` para verificar `blob:` en vez de `data:`), pero no se pudieron correr:
      el entorno de Playwright de la instancia `CREAR` está roto para cualquier spec — incluidos
      tests preexistentes sin relación con este change (ej. `detalleTicket.spec.js:350`, badges de
      estado/prioridad) — `abrirFormulario()` termina navegando a `/abm/agendaEventoTickets` en vez
      de quedarse en el formulario pedido. No es un problema introducido por esta implementación.
      El desarrollador decidió archivar el change igual, dejando esta task pendiente de correr una
      vez que se resuelva el problema de entorno/sesión de la instancia.
