## Why

En `abm/ingreso_reclamo`, al llegar a la categoría hoja del árbol de categorías (donde ya no hay más
subcategorías para elegir) se muestra el panel de carga de la solicitud (`#DIVRECLAMO`): un textarea
de observaciones y un input para adjuntar un archivo. Hoy el título del textarea no refleja bien la
acción ("Indique a continuación su reclamo") y, una vez ahí, el usuario perdió de vista qué categoría
y subcategoría eligió para llegar a ese punto — no hay ningún indicio visual de la ruta recorrida.

## What Changes

- Cambiar el título del textarea de observaciones (control `100201500`, `OBSERVACION`) de
  "Indique a continuación su reclamo" a "Ingrese a continuación su solicitud".
- Mostrar, por encima de ese título, la ruta completa de categorías recorrida hasta llegar a la hoja
  seleccionada (todos los niveles atravesados, no solo el primero y el último), separados por `/`
  — ej. `categoria/subcategoria_intermedia/hoja_final`.
- Cambiar el texto del botón (control `100201508`) de "Registrar Reclamo" a "Registrar solicitud".
- Mostrar, debajo de la ruta de categorías y por encima del título de `OBSERVACION`, el texto de
  ayuda de la categoría hoja seleccionada (campo `TEXTO_AYUDA` de la tabla de categorías de
  mensajes) — ya disponible en el cliente en `categoria.TEXTO_AYUDA` (misma respuesta de
  `getDatosCatMensajeWeb` que hoy alimenta la rama `ES_AYUDA == 1`), en negrita (sin el tamaño de
  fuente mayor que sí lleva la ruta de categorías).

## Capabilities

### New Capabilities
- `ingreso_reclamo/titulo-y-ruta-solicitud`: título del formulario de carga de solicitud y ruta de
  categorías recorrida, mostrados al llegar a una categoría hoja del asistente de reclamos.

### Modified Capabilities
(ninguna — no hay capabilities existentes registradas para este formulario; el change previo
`dm-ingreso-reclamo-cards-margen-icono`, ya archivado/cerrado, cubrió una zona distinta del mismo
formulario — el espaciado de las cards y el ícono de subcategorías, no la ruta de categorías ni el
panel de carga de la solicitud)

## Impact

**Código/formulario afectado:**
- `JK3-ADA/Forms/1002011566-ingreso_reclamo/eventos/1002011566-FORM_SCRIPTS.js` — nueva lógica para
  trackear la ruta de categorías recorrida (array global, se empieza a llenar desde el click en una
  card de categoría de 2do nivel en adelante) y para poblar el nuevo control con esa ruta al llegar a
  la hoja (`mostrarOpcionesCatMensaje`); en la misma función, rama `else`, agregar la población del
  texto de ayuda (`categoria.TEXTO_AYUDA`).
- Control `100201500` (`OBSERVACION`, textarea) del mismo formulario — cambia su propiedad `TITULO`.
- Control `100201508` (botón, hoy "Registrar Reclamo") — cambia su propiedad `TITULO`.
- Control nuevo (HTMLBOX, ubicado dentro de `DIVRECLAMO` antes de `100201500`) para mostrar la ruta de
  categorías — se crea con `crear_control`. Se extiende con un segundo `<div>` (mismo control, mismo
  `TEXTO`) para el texto de ayuda, sin crear un control adicional.

**Tools MCP para el cambio estructural:**
- `modificar_control` sobre `100201500` para el nuevo `TITULO`.
- `modificar_control` sobre `100201508` para el nuevo `TITULO` del botón.
- `crear_control` para el nuevo control de ruta de categorías dentro de `DIVRECLAMO` (`100472`);
  `modificar_control` sobre ese mismo control para agregar el `<div>` del texto de ayuda.
- `compilar_y_previsualizar` después de la tanda de cambios estructurales, protocolo obligatorio de
  este repo.

**Cambios de BD:** sin cambios de esquema — no se toca ningún SP/webservice/browser/reporte, solo
controles propios del formulario y su JS de eventos.

**Dependencias nuevas a declarar en `dependencias.json`:** ninguna — no se agrega ningún
webservice/browser/reporte nuevo.
