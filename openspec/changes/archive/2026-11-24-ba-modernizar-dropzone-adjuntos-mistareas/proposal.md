**Tarea JKmate:** #6915 -- Modernizar modal de adjuntar archivos en abm/misTareas (dropzone reutilizable)

## Why

En `abm/misTareas`, el modal `#modal-adjuntar-archivos-tarea` usa un `<input type="file">` con
estilo por defecto y exige un paso manual extra (botón `#BTN_AGREGAR_AD`) para procesar el archivo
elegido, y muestra siempre el panel de adjuntos aunque esté vacío. El desarrollador pidió modernizar
ese flujo (carga automática al elegir archivo, estilo dropzone) y, de paso, dejar la clase CSS nueva
ubicada en la Plantilla JK3 "Portal de Tickets" en vez de en el formulario, para poder reutilizarla
después en otros inputs file del sistema que usen esa misma plantilla — ya existe precedente de este
patrón con el componente de loading reutilizable (`portal_de_tickets/componente-loading-reutilizable`).

## What Changes

- Nueva clase CSS reutilizable para estilizar un `<input type="file">` como dropzone (ícono de
  nube/upload, texto "Elegí un archivo o arrastralo y soltalo aquí", subtexto de formatos
  permitidos, botón "Buscar archivos", borde punteado redondeado, fondo gris claro), agregada a
  `plantilla.css` de "Portal de Tickets" — no al CSS propio de `abm/misTareas`.
- En `abm/misTareas`, `#INPUT_ADJ` pasa a usar esa clase y a ocupar `col-12` (antes input chico +
  botón).
- **BREAKING** (comportamiento del formulario): se elimina el botón `#BTN_AGREGAR_AD` del DOM y su
  evento `170421183-17042424-BTN_AGREGAR_AD_CLICK.js`. La función `agregarArchivoDesdeAdjunto`
  pasa a dispararse automáticamente desde el evento `change`/`drop` de `#INPUT_ADJ`, sin paso manual
  intermedio.
- El panel `data-nombre_control="PANEL - #CONTROL_FORM_17042421"` (grilla de adjuntos) pasa a estar
  oculto por defecto y se muestra/oculta dinámicamente según haya o no filas en
  `CONTROL_FORM_17042422`.
- Rediseño visual de la grilla de adjuntos (estilo moderno, consistente con el resto del sistema).
- Sin cambios en la lógica de validación de extensiones (jpg/jpeg/png/pdf/txt) ni en el manejo de
  archivos que fallan la carga — solo se confirma que siga funcionando sin el botón.

## Capabilities

### New Capabilities
- `portal_de_tickets/dropzone-input-file-reutilizable`: clase CSS reutilizable en `plantilla.css` de
  "Portal de Tickets" para estilizar cualquier `<input type="file">` del sistema como dropzone
  (ícono, textos, botón "Buscar archivos"), sin acoplarse a ningún formulario puntual.

### Modified Capabilities
- `misTareas/modal-adjuntos-detalle-tarea`: su primer requerimiento describe el flujo actual con
  `#BTN_AGREGAR_AD` como paso manual explícito dentro de `#modal-adjuntar-archivos-tarea`; este
  change reemplaza ese flujo por disparo automático al elegir/soltar archivo, sin botón intermedio,
  y agrega el comportamiento de ocultar/mostrar el panel de adjuntos según su contenido.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421183-misTareas/` — control `#INPUT_ADJ` (`COD_PROCESO_SISTEMA_CONTROL
    17042423`), eliminación de `#BTN_AGREGAR_AD` (`COD_PROCESO_SISTEMA_CONTROL 17042424`) y su
    evento `170421183-17042424-BTN_AGREGAR_AD_CLICK.js`, función
    `agregarArchivoDesdeAdjunto(input)` en `eventos/170421183-FORM_SCRIPTS.js`, panel
    `CONTROL_FORM_17042421` / grilla `CONTROL_FORM_17042422`.
  - `JK3-ADA/Plantillas/Portal de Tickets/` — `plantilla.css` (clase nueva reutilizable).
- **Tools MCP para el cambio estructural**: `modificar_control` (estilo/clase/responsive de
  `#INPUT_ADJ`), `eliminar_control` (`#BTN_AGREGAR_AD`), edición directa de eventos `.js` ya
  existentes (`agregarArchivoDesdeAdjunto`, nuevo handler `change`/`drop` de `#INPUT_ADJ`), y las
  tools de edición de CSS/estructura de la Plantilla "Portal de Tickets" (sin AGENTS.md propio —
  confirmar con el desarrollador la tool/mecanismo exacto para editar `plantilla.css` antes de
  aplicar, ver `tasks.md`).
  Luego de cualquier tanda de cambios estructurales sobre el formulario: `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema (no hay DDL ni INSERT involucrados).
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
