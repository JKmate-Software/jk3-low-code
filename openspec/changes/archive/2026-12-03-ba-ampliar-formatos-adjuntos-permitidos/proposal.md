**Tarea JKmate:** #7089 -- Ampliar formatos de adjuntos permitidos en misTareas, detalleTicket, detalleTicketInterno y emisionReclamo

## Why

Un cliente no pudo adjuntar un `.xlsx` en uno de estos formularios porque fue rechazado por
"formato incompatible". Al revisar el código se confirmó que las listas de extensiones permitidas
(`extensionesPermitidas`) están hardcodeadas de forma independiente en cada uno de los cuatro
formularios y hoy **no son iguales entre sí** (`misTareas` ni siquiera acepta `docx`/`doc`, que los
otros tres sí). Además, formatos de imagen que el front ya sabe previsualizar como thumbnail
(`gif`, `bmp`, `webp`) están bloqueados en la carga por la misma validación.

## What Changes

- Unificar `extensionesPermitidas` en los cuatro formularios (`misTareas`, `detalleTicket`,
  `detalleTicketInterno`, `emisionReclamo`) a un mismo set.
- Agregar formatos de oficina de uso frecuente hoy no soportados: `xlsx`, `xls`, `csv`, `pptx`,
  `ppt`.
- Desbloquear en la carga los formatos de imagen que ya tienen soporte de previsualización pero
  están rechazados al subir: `gif`, `bmp`, `webp`.
- Extender `obtenerMimeTypePorExtension` (y equivalentes) y los bloques de ícono/previsualización
  del modal de adjuntos para que los formatos nuevos no-imagen (`xlsx`, `xls`, `csv`, `pptx`,
  `ppt`) resuelvan un mime type correcto y un ícono genérico acorde, en vez de caer en
  `application/octet-stream` o en el `<img>` genérico pensado para imágenes.
- Explícitamente fuera de alcance: formatos de video, validación de formato en el
  servidor/stored procedure (solo si existiera una capa adicional — no se crea nada nuevo del
  lado servidor), y formatos menos comunes (`rtf`, `odt`, `ods`, `zip`, `rar`).

## Capabilities

### New Capabilities

- `misTareas/formatos-adjuntos-permitidos`: set unificado de extensiones de adjunto permitidas al
  subir en `misTareas`, incluyendo los formatos de oficina e imagen nuevos, y su mime
  type/ícono/previsualización correspondiente.
- `detalle_ticket/formatos-adjuntos-permitidos`: mismo criterio unificado de extensiones
  permitidas para `detalleTicket`.
- `detalle_ticket_interno/formatos-adjuntos-permitidos`: mismo criterio unificado de extensiones
  permitidas para `detalleTicketInterno`.
- `emisionreclamo/formatos-adjuntos-permitidos`: **introduce por primera vez** una validación de
  extensión en `emisionReclamo` (hoy no tiene ninguna — acepta cualquier archivo, incluidos
  videos). Se confirmó que no existe `extensionesPermitidas` ni equivalente, ni un `accept` en el
  `<input type="file">` (`CONTROL_FORM_1704259`) de `form.html`. Decisión explícita del
  desarrollador (consultado por ambigüedad de alcance): agregar la misma validación unificada que
  los otros tres formularios, lo que cambia el comportamiento actual de este formulario puntual
  (deja de aceptar formatos no listados, incluido video).

### Modified Capabilities

(ninguna — no se identificó una capability existente de `acciones-adjuntos-*` cuyo *requirement*
cambie; las existentes son específicas de formato (p. ej. `acciones-adjuntos-txt`,
`acciones-adjuntos-pdf-docx`) y no cubren el criterio general de qué extensiones se aceptan.)

## Impact

- **Código/formulario afectado:**
  - `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
    - `extensionesPermitidas` (línea ~3103)
    - `obtenerMimeTypePorExtension` (línea ~3000)
    - arrays `adjuntoEsImagen`/`esImagen` del modal (línea ~960, ~2666, ~2857)
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`
    - `extensionesPermitidas` (línea ~1519)
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`
    - `extensionesPermitidas` (línea ~2113)
  - `JK3-ADA/Forms/170421171-emisionreclamo/eventos/170421171-FORM_SCRIPTS.js`
    - `agregarArchivoDesdeAdjunto` (línea ~267): hoy sin ninguna validación de extensión — acá se
      agrega `extensionesPermitidas` y el chequeo, por primera vez en este formulario.
    - `obtenerMimeTypePorExtension` (línea ~366): hoy solo resuelve `pdf`/`png`/`jpg`/`jpeg` — se
      extiende con el resto del set unificado.
    - `form.html`, `<input type="file" id="CONTROL_FORM_1704259">` (línea ~60): sin `accept` hoy;
      evaluar si corresponde agregarlo como refuerzo del lado del picker nativo (la validación
      real sigue siendo la del JS).
- **Tools MCP:** ninguna de estructura — son eventos de formulario ya existentes, se edita el
  `.js` directamente en `eventos/` (no `crear_evento_*`). Igual se requiere
  `compilar_y_previsualizar` después de editar cada formulario.
- **Cambios de BD:** sin cambios de esquema.
- **Dependencias nuevas:** ninguna a declarar en `dependencias/dependencias.json`.
