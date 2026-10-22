**Tarea JKmate:** #6334 -- HelpDesk: abrir articulo(s) por parametro codProcesoSistema

## Why

Hoy, para que un usuario llegue desde un formulario Low-Code al artículo de ayuda que lo documenta,
hace falta que navegue manualmente el portal `helpDesk` (categoría → artículo). El procedure
`HD_GET_ARTICULOS_XPROCESO` ya existe en la base y resuelve artículos publicados por
`COD_PROCESO_SISTEMA`, pero no está expuesto como webservice del formulario `helpDesk` ni el router
del portal sabe interpretar ese parámetro. Esto bloquea cualquier enlace directo ("ver ayuda de este
proceso") desde otros formularios hacia el artículo correcto.

## What Changes

- Linkear el procedure `HD_GET_ARTICULOS_XPROCESO` como webservice nuevo del formulario `helpDesk` y
  declararlo en `dependencias/dependencias.json`.
- Agregar un nuevo caso al router del portal (`initRouter`/`construirUrl` en
  `eventos/1125813947-FORM_SCRIPTS.js`) que acepte `codProcesoSistema` como parámetro de querystring
  y resuelva el o los artículos asociados llamando a ese webservice con `I_AUDIENCIA` según
  `usuarioAudiencia`.
- Definir el comportamiento según cantidad de resultados:
  - 0 artículos: mostrar un estado vacío claro, sin error.
  - 1 artículo: ir directo a la vista `articulo` de ese artículo (redirect interno, sin paso
    intermedio de listado).
  - 2+ artículos: mostrar una vista de listado con esos artículos (mismo patrón visual que la vista
    `categoria` ya existente).

## Capabilities

### New Capabilities
- `help_desk/apertura-articulo-por-proceso`: navegación del portal `helpDesk` a partir de un
  `codProcesoSistema` recibido por parámetro, resolviendo 0/1/N artículos asociados.

### Modified Capabilities
(ninguna — no cambia el comportamiento ya documentado en `help_desk/articulo-markdown-versionado` ni
en `articulos_helpdesk/edicion-metadata-articulo`)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1125813947-helpDesk/eventos/1125813947-FORM_SCRIPTS.js`
  (router `initRouter`/`construirUrl`).
- **Tools MCP para el cambio estructural:** `linkear_webservice_formulario` (o la tool de crear
  webservice desde procedure si `HD_GET_ARTICULOS_XPROCESO` no está dado de alta como webservice en
  ningún formulario todavía) para exponer `HD_GET_ARTICULOS_XPROCESO`; edición directa del `.js` del
  evento existente para el nuevo caso del router (evento ya existente, no requiere
  `crear_evento_formulario`).
- **Cambios de BD:** sin cambios de esquema — el procedure `HD_GET_ARTICULOS_XPROCESO` ya existe y
  está operativo (confirmado con `extract_ddl`); no requiere script en `db-scripts/`.
- **Dependencias nuevas a declarar:** `HD_GET_ARTICULOS_XPROCESO` en
  `dependencias/dependencias.json` del formulario `helpDesk`.
