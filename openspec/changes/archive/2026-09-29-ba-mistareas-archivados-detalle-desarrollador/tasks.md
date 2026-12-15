## 1. Columna "Desarrollador" en GRID_ARCHIVADOS

- [x] 1.1 Agregar la columna "Desarrollador" (campo `DESARROLLADOR_ACTUAL`) a `GRID_ARCHIVADOS`
  (`COD_PROCESO_SISTEMA_CONTROL` 170422486) con la tool MCP `agregar_columna_grilla` — no editar
  `form.json`/`form.html` a mano. Verificar con `compilar_y_previsualizar` (`exitoso: true`) y una
  lectura fresca de `form.json` buscando la columna nueva por su `ID`.
- [x] 1.2 En `eventos/170421183-FORM_ONLOAD.js`, ocultar la columna nueva para usuarios no-admin
  siguiendo el patrón ya usado para `BTN_FILTROS` (`if (_usuario.ES_ADMIN !== 1) { $('#ID_COLUMNA').parent().addClass('d-none'); }`,
  línea ~108). Verificar cargando el formulario logueado como usuario no-admin: la columna no debe
  aparecer en el modal Archivados.
  - Implementado con una variante del patrón: como es una columna de grilla (no un control de
    formulario), el `<th>`/`<td>` se compilan siempre visibles, así que se ocultan por posición
    estructural con CSS (`#GRID_ARCHIVADOS thead th:nth-child(5), tbody td:nth-child(5) { display:
    none; }`, mismo bloque `if (_usuario.ES_ADMIN !== 1)`), con comentario explicando el porqué.
    Confirmado tanto por el desarrollador (ver 1.3) como por el test automatizado 3.1, que verifica
    específicamente que esa celda queda oculta para no-admin.
- [x] 1.3 Verificar manualmente (con captura o descripción explícita de lo visto) que, logueado como
  admin, la columna "Desarrollador" aparece con el nombre correcto tanto viendo solo las tareas
  propias como usando el filtro para ver tareas de todos los desarrolladores.
  - Confirmado por el desarrollador: logueado como admin, la columna "Desarrollador" aparece con el
    nombre correcto tanto sin filtro como usando el filtro de todos los desarrolladores; logueado
    como no-admin, la columna no aparece.

## 2. Botón "Ver detalle" en GRID_ARCHIVADOS

- [x] 2.1 En `eventos/170421183-FORM_SCRIPTS.js`, dentro del `forEach` sobre `tareasArchivadas`
  (función `recargarTareas`, líneas ~789-803), anteponer al HTML del botón "Desarchivar" un nuevo
  botón "Ver detalle" que reutilice el markup de `GRID_MISTICKETS` en
  `170421179-misTicketsInterno/eventos/170421179-FORM_SCRIPTS.js` (líneas 192-200): mismo `style`
  inline, misma clase `d-flex align-items-center gap-2` y `<div class="icon-ellipsis"></div>`, con
  `onclick="verDetalleTarea(${codigo})"` y sin `onmousedown`/apertura en nueva pestaña. Verificar
  editando el archivo `.js` directamente (evento ya existente, no requiere `crear_evento_*`) y
  corriendo `compilar_y_previsualizar` después del cambio.
- [x] 2.2 Verificar manualmente que, en el modal Archivados, cada fila muestra "Ver detalle" a la
  izquierda de "Desarchivar", que el click abre el modal de detalle (`verDetalleTarea`) con los datos
  correctos de esa tarea archivada, y que "Desarchivar" sigue funcionando exactamente igual que
  antes.
  - Confirmado por el desarrollador: "Ver detalle" abre el modal de detalle con los datos correctos de
    la tarea archivada; "Desarchivar" sigue funcionando igual que antes.
- [x] 2.3 Bugs encontrados en la primera verificación manual de 2.2, corregidos:
  - `modal-archivados` (`ORDEN` 20) se pintaba encima de `modal-detalle-tarea` (`ORDEN` 12) al abrir
    "Ver detalle" desde Archivados, tapándolo por completo -- se bajó el `ORDEN` de `modal-archivados`
    a 2 con `modificar_control` para que quede antes en el DOM.
  - El título del modal de detalle mostraba HTML crudo (ej. `#D-<span ...>#D-5874</span> · <span>...
    </span>`) para tareas archivadas: `tareasArchivadas.forEach` mutaba en el lugar los mismos objetos
    tarea referenciados por `window.tareasMap` (usados por `verDetalleTarea` para el título) --
    se cambió a construir un array nuevo `filasArchivadas` (con `.map`, sin mutar `tareasArchivadas`)
    para poblar `GRID_ARCHIVADOS`.
  - Los botones "Ver detalle" y "Desarchivar" no quedaban uno al lado del otro dentro de
    `BTN_ACCIONES` -- se envolvieron ambos en un `<div class="d-flex align-items-center gap-2">`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/misTareas.spec.js` (crear el archivo si no existe), agregar un caso que
  loguee como usuario no-admin, abra el modal Archivados y verifique: (a) cada fila de
  `GRID_ARCHIVADOS` muestra el botón "Ver detalle" con `icon-ellipsis` a la izquierda de
  "Desarchivar", (b) el click en "Ver detalle" abre el modal de detalle con los datos de la tarea
  correspondiente, y (c) la columna "Desarrollador" no está presente.
  - Agregado el test `usuario no admin: cada fila de Archivados muestra "Ver detalle" junto a
    "Desarchivar" y no muestra la columna Desarrollador`. Bloqueado inicialmente porque el helper
    `abrirMisTareasComoNoAdmin` (ya existente, de `ba-mis-tareas-filtro-desarrollador-admin`) lee
    `config.credencialesCliente`, ausente en `playwright/local/CREAR.json` -- el desarrollador
    confirmó las credenciales (BAUTISTAR / mismo baseUrl) y se completó esa clave en el config local
    (no versionado). Corregido además un selector ambiguo (`#modal-detalle-tarea .modal-title`
    matcheaba también el modal "Derivar tarea" anidado dentro del detalle). **Corrida contra la
    instancia real: PASA.**
- [x] 3.2 Agregar un caso que loguee como usuario admin y verifique que la columna "Desarrollador"
  aparece en `GRID_ARCHIVADOS` con el nombre correcto, tanto sin usar el filtro de "ver todas las
  tareas" como después de usarlo.
  - Agregado el test `usuario admin: Archivados muestra la columna Desarrollador con el nombre
    correcto, sin filtro y usando "todos los desarrolladores"`. El usuario admin de prueba
    (`USUARIOPRO`) no tenía ninguna tarea propia en estado ARCHIVADO en la instancia real, así que el
    test arranca creando una tarea propia del admin (misma UI que el resto de la suite) y
    archivándola con la función `cambiarEstadoTarea` ya existente del evento (mismo mecanismo del
    botón "Desarchivar", en sentido inverso -- la UI no tiene ninguna acción para archivar), en vez de
    depender de datos preexistentes (mismo criterio de fondo que el test ya existente de orden por
    fecha en Archivados, línea 1218, que también arranca con datos insuficientes si la instancia no
    tiene ARCHIVADO acumuladas). Corregido además un selector ambiguo (DataTables clona el `<thead>`
    para el scroll horizontal; se agregó `:visible` para desambiguar). **Corrida contra la instancia
    real: PASA.**
