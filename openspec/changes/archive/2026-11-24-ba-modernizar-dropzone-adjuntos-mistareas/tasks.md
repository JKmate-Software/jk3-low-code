## 1. Clase CSS reutilizable en la Plantilla "Portal de Tickets"

- [x] 1.1 Revisar `plantilla.css` de `JK3-ADA/Plantillas/Portal de Tickets/` y confirmar que no
      exista ya una clase con el nombre elegido (ej. `jkmt-dropzone-file`) antes de agregarla.
- [x] 1.2 Agregar la clase CSS del dropzone a `plantilla.css` (editado directo como archivo, sin
      tool MCP — no existe mecanismo de "compilación" para Plantillas): ícono de nube/upload, texto
      principal, subtexto de formatos permitidos y botón "Buscar archivos", borde punteado
      redondeado, fondo gris claro, todo centrado, sin acoplar ningún selector a `abm/misTareas`.
      Verificar aplicando la clase a un `<input type="file">` de prueba y confirmando el render
      visual esperado.

## 2. Input de adjuntos en abm/misTareas (`#INPUT_ADJ`)

- [x] 2.1 `modificar_control` sobre `#INPUT_ADJ` (`COD_PROCESO_SISTEMA_CONTROL 17042423`): aplicar
      la clase CSS nueva y cambiar su `RESPONSIVE` a `col-12`.
- [x] 2.2 Editar `eventos/170421183-FORM_SCRIPTS.js`: agregar binding jQuery (`$(...)`, nunca
      `document.getElementById`/`querySelector`) sobre el evento `change` de `#INPUT_ADJ` que
      invoque `agregarArchivoDesdeAdjunto(this)` automáticamente. Verificar seleccionando un
      archivo compatible y confirmando que se agrega a la grilla sin ningún botón.
- [x] 2.3 Agregar manejo de `dragover`/`drop` sobre el contenedor dropzone de `#INPUT_ADJ`:
      asignar los archivos soltados a `input.files` vía `DataTransfer` y disparar la misma
      `agregarArchivoDesdeAdjunto(input)` (sin bifurcar la lógica de agregado). Verificar
      arrastrando y soltando un archivo compatible.
- [x] 2.4 Confirmar (sin modificar su lógica interna) que `agregarArchivoDesdeAdjunto` sigue
      soportando selección múltiple y sigue acumulando/avisando los archivos que fallan
      (extensión no permitida u otro error) al finalizar el procesamiento de la selección.
      Verificar seleccionando varios archivos juntos, incluyendo al menos uno con extensión no
      permitida.

## 3. Eliminar el botón manual `#BTN_AGREGAR_AD`

- [x] 3.1 `eliminar_control` sobre `#BTN_AGREGAR_AD` (`COD_PROCESO_SISTEMA_CONTROL 17042424`).
- [x] 3.2 Tras compilar (grupo 5), verificar en `eventos/` que no quede huérfano el archivo
      `170421183-17042424-BTN_AGREGAR_AD_CLICK.js`; si `eliminar_control` no lo elimina
      automáticamente, comentar su contenido con fecha + autor (convención del repo: no borrar
      código) en vez de borrar el archivo directamente.

## 4. Panel y grilla de adjuntos

- [x] 4.1 Editar `eventos/170421183-FORM_SCRIPTS.js`: agregar función que muestre/oculte el panel
      `data-nombre_control="PANEL - #CONTROL_FORM_17042421"` según si la grilla
      `CONTROL_FORM_17042422` tiene filas (`FuncionesGrillas`/`.data(id).filas`), invocada tanto al
      agregar como al eliminar una fila. Verificar: panel oculto con grilla vacía, visible tras
      cargar el primer adjunto, oculto de nuevo tras eliminar el último.
- [x] 4.2 `modificar_columna_grilla`/estilos sobre `CONTROL_FORM_17042422` para modernizar
      visualmente la grilla de adjuntos, consistente con el resto del sistema. Verificar
      visualmente tras compilar.

## 5. Compilación y verificación

- [x] 5.1 Ejecutar `compilar_y_previsualizar` sobre `abm/misTareas` y esperar `exitoso: true`.
- [x] 5.2 Releer en frío `form.json`/`form.html` (búsqueda puntual por ID, no
      `obtener_estado_formulario`) y confirmar: `#INPUT_ADJ` con `col-12` y la clase nueva,
      `#BTN_AGREGAR_AD` ausente del DOM, panel `CONTROL_FORM_17042421` sin estar forzado visible
      por defecto.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar `playwright/specs/mistareas.spec.js` (o el spec existente de `misTareas` que
      cubra el modal de adjuntos) para: seleccionar un archivo compatible y confirmar que se agrega
      sin presionar ningún botón; seleccionar un archivo no compatible y confirmar el mensaje de
      error; seleccionar varios archivos (uno inválido entre ellos) y confirmar que los válidos se
      cargan igual; confirmar que el panel de adjuntos está oculto sin archivos y visible tras
      cargar uno.

## 7. Verificación manual

- [x] 7.1 Confirmar con el desarrollador (captura de pantalla) el estilo visual del dropzone
      (ícono, textos, botón, borde punteado, fondo gris claro) y de la grilla modernizada, ya que es
      el único aspecto que Playwright no puede validar por sí solo.
- [x] 7.2 Confirmar manualmente el comportamiento de drag & drop (soltar un archivo sobre el
      dropzone), ya que no siempre es practicable simularlo de forma confiable en Playwright sobre
      un `<input type="file">` nativo.
