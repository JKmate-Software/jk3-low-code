**Tarea JKmate:** #5993 -- Form abm/misTareas: filtro de desarrollador para admins

## Why

Hoy el formulario `abm/misTareas` solo permite ver las tareas del desarrollador logueado: el botón
"Filtros" (que expande un menú ya desarrollado con filtros y selector de desarrollador) es visible
para cualquier usuario, aunque ese menú no tiene sentido de uso para quien no es administrador (solo
puede consultar sus propias tareas de todos modos). Los administradores necesitan poder cambiar el
desarrollador consultado y disparar la búsqueda explícitamente, sin depender de la carga automática.

## What Changes

- El botón "Filtros" (`BTN_FILTROS`, control `17042366`) pasa a mostrarse únicamente cuando
  `_usuario.ES_ADMIN === 1`. Para usuarios no administradores queda oculto -- sin cambios en su
  experiencia actual (siguen viendo solo sus propias tareas, cargadas automáticamente al abrir el
  formulario).
- Dentro del menú de filtros ya existente (`#COLLAPSE_FILTROS`), se agrega un botón nuevo "Buscar"
  que dispara la búsqueda de tareas con los filtros seleccionados (incluido el desarrollador elegido
  en el selector ya presente en ese menú), sin necesidad de haber tocado previamente ningún filtro
  puntual.
- El selector de desarrollador ya presente en el menú de filtros pasa a ser funcional: al buscar, las
  tareas mostradas corresponden al desarrollador seleccionado (en vez de siempre al desarrollador
  logueado).
- Al abrir el formulario, el select "Desarrollador" queda preseleccionado en el desarrollador
  logueado. Si un admin lo deselecciona explícitamente y presiona "Buscar", el filtro de desarrollador
  se envía vacío (`undefined`) y el tablero trae las tareas de todos los desarrolladores.
- El procedimiento `GET_ASIGNACION_DESARROLLADORES` se amplía (vía script SQL pendiente) con los
  parámetros `IN_COD_DESARROLLADOR_RESP`, `IN_ESTADO_ASIGNACION`, `IN_COD_TIPO_ASIGNACION_JK3` e
  `IN_COD_EMPRESA`; además, este change empieza a enviar dos parámetros que el procedimiento ya tenía
  sin usar (`IN_PRIORIDAD`, `IN_COD_ASIGNACION_JK3`).
- Los selects "Desarrollador", "Desarrollador responsable", "Tipo" y "Empresa" del panel de filtros
  pasan a poblarse dinámicamente contra la base al abrir el formulario. "Prioridad" y "Estado" usan
  listas fijas de valores (no hay tabla de referencia para ninguno de los dos).
- Nuevo filtro "Código de tarea": input de texto dentro del panel que, al presionar "Buscar", filtra
  el tablero por coincidencia exacta con el número ingresado (mismo patrón que el filtro de N° de
  ticket ya usado en `misTicketsInterno`).
- El botón "Buscar" se reubica al final del panel de filtros (abajo a la derecha), después de todos
  los demás controles.

## Capabilities

### New Capabilities
- `misTareas/filtro-desarrollador-admin`: visibilidad condicional del botón de filtros para admins y
  búsqueda de tareas por desarrollador seleccionado desde ese menú.

### Modified Capabilities
(ninguna -- `misTareas/actualizacion-automatica-listado` no cambia: la carga automática al abrir el
formulario se mantiene igual para todos los usuarios)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas` (`abm/misTareas`).
  - Evento `170421183-FORM_ONLOAD.js`: agregar la condición de visibilidad de `BTN_FILTROS` según
    `_usuario.ES_ADMIN`, poblar los selects ajax del panel (Desarrollador, Desarrollador responsable,
    Tipo, Empresa) y precargar Prioridad/Estado con sus listas fijas, y preseleccionar el desarrollador
    logueado en el select "Desarrollador".
  - Evento `170421183-17042366-BTN_FILTROS_CLICK.js`: sin cambios de comportamiento (sigue haciendo
    toggle del collapse; la visibilidad del botón se resuelve en el onLoad).
  - Evento `170421183-170422529-BTN_BUSCAR_FILTROS_CLICK.js` (ya existente): pasa a leer también
    Prioridad, Desarrollador responsable, Estado, Tipo, Empresa y el nuevo input "Código de tarea", y
    a mandar `undefined` para Desarrollador cuando el select quedó deseleccionado.
  - Nuevo control `INPUT_TEXT` "Código de tarea" dentro de `#COLLAPSE_FILTROS`, creado con la tool MCP
    `crear_control` (no se edita `form.html`/`form.json` a mano).
  - Reposicionar (`modificar_control`, propiedad `ORDEN`) el botón "Buscar" (`BTN_BUSCAR_FILTROS`,
    control `170422529`) al final del panel de filtros.
- **Tools MCP para el cambio estructural**: `crear_control` (input "Código de tarea"),
  `modificar_control` (reposicionar el botón Buscar), edición directa de los `.js` existentes
  (`FORM_ONLOAD`, `BTN_BUSCAR_FILTROS_CLICK`, `FORM_SCRIPTS`), `linkear_webservice_formulario`
  (nueva dependencia `PROC_GET_DESARROLLADORES` y `listar_empresas`), y `compilar_y_previsualizar` al
  final del lote.
- **Cambios de BD**: script SQL en `db-scripts/misTareas/pendientes/` que agrega a
  `GET_ASIGNACION_DESARROLLADORES` los parámetros `IN_COD_DESARROLLADOR_RESP`, `IN_ESTADO_ASIGNACION`,
  `IN_COD_TIPO_ASIGNACION_JK3` e `IN_COD_EMPRESA` (todos NULL-safe). Sin cambios de esquema (tablas,
  índices, triggers). Ver `design.md` para el detalle de cada parámetro.
- **Dependencias nuevas**: `PROC_GET_DESARROLLADORES` (webservice ya existente en el catálogo,
  `COD_METODO_WEBSERVICE 1123566`, para poblar Desarrollador/Desarrollador responsable) y
  `listar_empresas` (webservice ya existente, `COD_METODO_WEBSERVICE 1008491`, para poblar Empresa).
  `TIPO_ASIGNACION_JK3` ya está declarado en `dependencias/dependencias.json` y se reutiliza tal cual
  para poblar Tipo. Ambas dependencias nuevas se linkean con confirmación explícita del desarrollador
  antes de aplicarse (ver `AGENTS.md`/`CLAUDE.md` del formulario).
