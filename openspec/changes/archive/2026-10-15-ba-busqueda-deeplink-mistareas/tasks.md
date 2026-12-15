## 1. Control de búsqueda

- [x] 1.1 Crear el control INPUT TEXT con clase `barraBusqueda` en `abm/misTareas`
      (`170421183-misTareas`) con la tool MCP `crear_control`, replicando los estilos del input
      `#barraBusqueda` de `abm/misTicketsInterno` (`170421179-misTicketsInterno`), y verificar que
      la tool devuelve el `ID` del control creado.

      **Decisión tomada durante la implementación (confirmada con el desarrollador):** `abm/misTareas`
      ya tiene OTRO input con clase `barraBusqueda` dentro del modal "Archivados"
      (`CONTROL_FORM_170422488`), y la función global `moverBusqueda()` (`Plantillas/Portal de
      Tickets/plantilla.js`, invocada en cada `recargarTareas()`) engancha CUALQUIER elemento
      `.barraBusqueda` al filtro real de `GRID_ARCHIVADOS` (DataTables) -- un efecto no descripto en
      el proposal/spec. Para evitarlo, el control nuevo (`barraBusquedaMisTareas`, ID real
      `170772587`) usa la clase `barraBusquedaKanban` (no `barraBusqueda`), y el estilo visual
      (ícono de lupa, padding) se replicó a mano en un control HTMLBOX nuevo
      (`CSS_BARRA_BUSQUEDA_KANBAN`, ID `170772588`, `<style>` propio del formulario) en vez de
      depender de la regla global `#barraBusqueda, .barraBusqueda` de `plantilla.css`. El filtro en
      tiempo real de la tarea 2.1 debe bindearse a `.barraBusquedaKanban`, no a `.barraBusqueda`.
- [x] 1.2 Reposicionar el control con `mover_control` para que quede, en el layout superior,
      entre el bloque de título/descripción y los botones `BTN_FILTROS`, `BTN_ARCHIVADOS`,
      `BTN_REFRESCAR_TAREAS` y `BTN_AGREGAR_TAREA`, centrado horizontalmente, usando la propiedad
      `RESPONSIVE` (clases Bootstrap) para el ancho -- nunca estilos en línea.

      **Superado por 6.6/6.7/6.9/6.10**: tras iterar en vivo con el desarrollador, la posición final
      no es "entre título y botones" sino dentro del panel de filtros (`COLLAPSE_FILTROS`), como
      primer campo, `col-12` -- ver esas tasks para el detalle y la confirmación visual final.

## 2. Filtro en tiempo real

- [x] 2.1 Editar `eventos/170421183-FORM_SCRIPTS.js` para agregar, en `SCRIPT`, una función
      camelCase de filtrado y bindearla al evento `keyup`/`input` del nuevo control `barraBusqueda`
      usando jQuery (prohibido `document.getElementById`/`querySelector`), que filtre el tablero
      kanban usando únicamente los datos ya presentes en `window.tareasMap` (sin invocar
      `WebserviceJKMT.Ejecutar`), y verificar que el archivo guarda sin errores de sintaxis.

      Implementado como `filtrarTareasKanban(texto)` (más el helper `coincideBusquedaKanban`),
      bindeada con `$(document).on('keyup input', '.barraBusquedaKanban', ...)` (clase renombrada,
      ver tarea 1.1). Matchea por `NOMBRE_ASIGNACION`, `D-<COD_ASIGNACION_JK3>`, `T-<NRO_TICKET>`,
      `RAZON_SOCIAL` y `NOMBRE_TIPO_ASIGNACION`, recorriendo `Object.values(window.tareasMap)` (sin
      pasar por la paginación -- todas las coincidencias se muestran de una) y excluyendo
      `ESTADO_ASIGNACION === 'ARCHIVADO'` (fuera del tablero kanban). Al vaciar el input, restaura
      llamando a `recargarTareas()` (único punto que reconstruye paginación/orden normal), lo cual
      sí dispara `WebserviceJKMT.Ejecutar` -- consistente con el Scenario "Vaciar la barra...", que
      no prohíbe esa llamada (solo la prohíbe mientras se tipea/filtra).
- [x] 2.2 Verificar manualmente que, tipeando en la barra, el tablero kanban filtra las tarjetas
      visibles y que, al vaciar el input, vuelve a mostrar el listado completo según la paginación
      normal (confirmación del desarrollador, preferentemente con captura).

      Confirmado explícitamente por el desarrollador en vivo durante esta sesión -- de hecho, el
      desarrollador fue quien detectó los bugs de 6.1 (mensaje vacío) y 6.2 (lentitud al vaciar)
      probando este flujo, ya corregidos.

## 3. Deep-link `detalleT`

- [x] 3.1 Editar el evento de carga del formulario donde ya se arma `window.tareasMap`
      (`eventos/170421183-FORM_ONLOAD.js` o `FORM_SCRIPTS.js`, el que corresponda) para leer
      `RequestJKMT.Query.get("detalleT")` al finalizar la carga.

      Implementado en `FORM_SCRIPTS.js`: `detalleTareaURLPendiente = RequestJKMT.Query.get('detalleT')`
      se lee una sola vez en la cabecera del archivo (junto al resto de constantes), y se resuelve
      dentro del callback de éxito de `recargarTareas()` (`GET_ASIGNACION_DESARROLLADORES`), justo
      después de que `window.tareasMap` queda completo -- es el único punto que arma ese mapa, y
      `FORM_ONLOAD.js` ya lo invoca en la carga inicial (línea 17, antes de
      `iniciarPollingRecargaTareas()`).
- [x] 3.2 Si el código leído corresponde al `COD_ASIGNACION_JK3` de una tarea presente en
      `window.tareasMap`, invocar `verDetalleTarea(codigo)`; si no corresponde a ninguna, no hacer
      nada (sin mensaje de error ni consulta adicional al servidor). Verificar ambos casos
      manualmente navegando a `abm/misTareas?detalleT=<codigo existente>` y
      `abm/misTareas?detalleT=<codigo inexistente>`.

      Implementado con el mismo patrón de lookup que `verDetalleTarea`/`cambiarEstadoTarea` (clave
      compuesta primero, fallback a `COD_ASIGNACION_JK3` bare -- misTareas/tarjetas-descanso-
      compartido). El flag `detalleTareaURLPendiente` se limpia (`= undefined`) apenas se evalúa,
      haya coincidencia o no, para no reabrir el modal en recargas posteriores (drag&drop, polling de
      `iniciarPollingRecargaTareas()`, cambios de filtro). Confirmado explícitamente por el
      desarrollador en vivo durante esta sesión (ambos casos, código existente e inexistente).

## 4. Compilación y verificación

- [x] 4.1 Ejecutar `compilar_y_previsualizar` sobre `abm/misTareas` y esperar `exitoso: true`.

      Compilado dos veces durante la sesión (tras la tanda de controles, y de nuevo tras editar
      `FORM_SCRIPTS.js`), ambas con `exitoso: true`.
- [x] 4.2 Releer en frío `form.html` buscando el `ID` del control nuevo y verificar que aparece con
      la clase `barraBusqueda` y en la posición esperada (entre título/descripción y los 4 botones
      existentes).

      Verificado con lectura fresca de `form.html` en cada tanda de cambios (ver 6.6-6.10 para la
      posición final real, dentro del panel de filtros). El CSS de `CSS_BARRA_BUSQUEDA_KANBAN`
      también aparece compilado. Confirmado visualmente por el desarrollador en vivo (sin captura de
      `capturar_vista_previa_formulario` -- confirmación directa en el navegador real).

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear/actualizar `playwright/specs/misTareas.spec.js` cubriendo: tipear en la barra de
      búsqueda filtra las tarjetas visibles del kanban; vaciar la barra restaura el listado
      completo.

      Agregados al final del spec existente: `'tipear en la barra de búsqueda filtra las tarjetas
      visibles del kanban'` y `'vaciar la barra de búsqueda restaura el listado completo del
      kanban'`, reutilizando `abrirMisTareas()` y el patrón `test.skip(...)` ya usado en el resto del
      archivo para casos que dependen del estado real de datos (sin tareas, sin NOMBRE_ASIGNACION
      utilizable, etc.).
- [x] 5.2 Agregar casos en el mismo spec para el deep-link: navegar a
      `abm/misTareas?detalleT=<codigo existente>` abre el detalle de esa tarea automáticamente;
      navegar con un código inexistente carga el formulario normalmente sin error visible.

      Agregados `'deep-link ?detalleT=<código existente> abre automáticamente el detalle de esa
      tarea'` (relevando un código real vía `window.tareasMap` antes de navegar, y reutilizando
      `abrirMisTareasConQuery()` ya existente en el spec) y `'deep-link ?detalleT=<código
      inexistente> carga el tablero normalmente sin error visible'`.

      A pedido explícito del desarrollador, no se corrió la suite en esta sesión -- validó el flujo
      completo (búsqueda y deep-link) a mano contra la instancia real y confirmó que funciona. Los
      tests quedan escritos para la próxima corrida de este spec.

## 6. Hallazgos detectados por el desarrollador durante la revisión (no estaban en el proposal/spec originales)

- [x] 6.1 Bug: al filtrar, el mensaje de columna vacía ("No hay tareas asignadas") dejaba de
      aparecer en columnas que quedaban sin tarjetas por el filtro -- `actualizarContadores()` (el
      único punto que arma ese mensaje) no se llama durante el filtro a propósito (sus contadores
      salen de `window.kanbanPaginacion`, el total SIN filtrar, que no se toca mientras se filtra).
      Agregado `actualizarMensajeVacioKanbanFiltrado()`, que mira el DOM ya filtrado de cada columna
      y agrega/saca un mensaje propio ("Sin resultados para la búsqueda", distinto texto para no
      confundirlo con "no hay tareas asignadas" real) -- se llama al final de `filtrarTareasKanban()`.
- [x] 6.2 Bug: al vaciar la barra se sentía lento -- `filtrarTareasKanban` estaba bindeada a
      `'keyup input'` a la vez, así que al borrar el último caracter se disparaban dos
      `recargarTareas()` (una llamada a `GET_ASIGNACION_DESARROLLADORES` por cada evento) casi
      simultáneas. Cambiado a bindear solo `'input'`.
- [x] 6.3 **Primer intento (6.3 original) revertido a pedido del desarrollador** ("quedo horrible
      la pocicion de la searchbar"): forzar descripción y barra de búsqueda cada una a su propia
      fila completa (`col-12`) partía el header en 3 filas apiladas. Layout final pedido:
      título a la izquierda, barra de búsqueda y los 4 botones **compartiendo la misma fila** en
      pantallas medianas/grandes, con los botones apilándose en una columna "más limpia" al achicar
      la pantalla (no un wrap horizontal desprolijo). La descripción vuelve a quedar DESPUÉS del
      bloque título+búsqueda+botones (sigue siendo la primera fila `col-12` completa que aparece, es
      decir, sigue debajo del título -- no comparte fila con nada).
- [x] 6.4 Barra de búsqueda: `RESPONSIVE` de `"col-12 col-md-4 mx-auto"` a `"col-12 col-md-4"` (sin
      `mx-auto` -- ya no se busca centrarla sola, sino que comparta la fila con título y botones).
- [x] 6.5 Contenedor de botones (`CONTENEDOR_BOTONES_MISTAREAS`, `170772589`, pedido de agrupar en
      un div de la ronda anterior): `RESPONSIVE` a `"col-12 col-md-auto ms-md-auto"` -- a partir de
      `md` comparte fila con título/búsqueda (empujado a la derecha por `ms-md-auto`); por debajo de
      `md` ocupa el ancho completo, fila propia. Cada botón (`BTN_FILTROS`, `BTN_ARCHIVADOS`,
      `BTN_REFRESCAR_TAREAS`, `BTN_AGREGAR_TAREA`) pasa de `"col-auto ..."` a `"col-12 col-md-auto
      ..."`, así se apilan verticalmente (uno debajo del otro, ancho completo) por debajo de `md` y
      vuelven a `col-auto` en fila a partir de `md`. Se sacó el `ms-auto` que tenía `BTN_FILTROS` (ya
      no hace falta, lo reemplaza el `ms-md-auto` del contenedor) y la clase `position-relati` de
      `BTN_ARCHIVADOS` (ya venía truncada/rota por el límite de 50 caracteres de `RESPONSIVE` -- no
      es una clase CSS real, así que sacarla no cambia nada funcional).

      Orden final en `form.json`: título → barra de búsqueda → `CONTENEDOR_BOTONES_MISTAREAS` →
      descripción → resto. Compilado y verificado en frío. **Este layout completo (6.3-6.5) fue
      revertido en 6.6 a pedido del desarrollador tras verlo en vivo -- queda documentado acá como
      historial de la decisión, no refleja el estado final.**

- [x] 6.6 **Revertido de nuevo a pedido explícito del desarrollador** ("no me gusto nada deja como
      estaba en el diseño original y mete esa search dentro del panel de filtros y listo"): se
      deshace por completo el layout de 6.3-6.5. `CONTENEDOR_BOTONES_MISTAREAS` (`170772589`)
      eliminado con `eliminar_control`; los 4 botones (`BTN_FILTROS`, `BTN_ARCHIVADOS`,
      `BTN_REFRESCAR_TAREAS`, `BTN_AGREGAR_TAREA`) vueltos a la raíz del formulario con su `RESPONSIVE`
      original exacto (`"col-auto ms-auto d-flex align-items-center"`,
      `"col-auto d-flex align-items-center position-relati"`, `"col-auto d-flex align-items-center"`
      x2) y en su orden original; la descripción (`CONTROL_FORM_17042360`) vuelve a quedar después de
      los 4 botones, igual que antes de este change. El orden raíz final coincide con el diseño
      original previo a esta sesión (título → 4 botones → descripción → `COLLAPSE_FILTROS` → resto).
- [x] 6.7 La barra de búsqueda (`barraBusquedaMisTareas`, `170772587`) se mueve adentro del panel de
      filtros (`COLLAPSE_FILTROS`, `17042367`), como un campo más junto al resto (`RESPONSIVE` a
      `"col-md-4"`, igual convención que sus hermanos), ubicada después de "Código de tarea"
      (`INPUT_COD_TAREA_FILTRO`) y antes de "Desarrollador". El filtro en tiempo real (tarea 2.1)
      sigue funcionando igual -- el binding es por clase `.barraBusquedaKanban`, no depende de dónde
      viva el control en el DOM. **Nota, no implementada a menos que se pida:** al estar ahora dentro
      del panel, no se la conectó con `BTN_LIMPIAR_FILTROS` (no se vacía sola al limpiar el resto de
      los filtros) ni con el badge contador de filtros activos -- se mantiene como un filtro en
      cliente 100% independiente del resto del panel, tal cual pedía el spec original.
      `specs/misTareas/busqueda-tiempo-real-tareas/spec.md` actualizado para reflejar esta posición
      final (requirement "Posición y estilo de la barra de búsqueda").
- [x] 6.8 Bug de altura de columnas del kanban (ajeno al proposal/spec original, pedido explícito
      del desarrollador en esta sesión): el header de la columna "FINALIZA DESARROLLO" wrappeaba a 2
      líneas por ser más largo que el resto de los nombres de estado, quedando más alto que las
      demás columnas. Creado un control HTMLBOX nuevo y separado (`CSS_ALTURA_HEADER_KANBAN`, ID
      `170772590`) con una regla CSS acotada a `#board .card-header` que trunca el nombre del estado
      con elipsis en una sola línea (`white-space: nowrap; text-overflow: ellipsis`) en vez de
      dejarlo wrappear -- garantiza la misma altura de header en las 6 columnas sin importar el
      largo del nombre, a costa de truncar visualmente "FINALIZA DESARROLLO" si el ancho de columna
      es muy angosto (ningún cambio de texto/datos).

      Compilado y verificado en frío (orden raíz, contenido del panel de filtros, y presencia del
      nuevo control CSS, todos confirmados contra `form.json`/`form.html`). Confirmado visualmente
      por el desarrollador en vivo -- las 6 columnas quedan con la misma altura de header.

- [x] 6.9 Bug introducido por 6.6 (no notado hasta esta ronda): el control HTMLBOX vacío
      `CONTROL_FORM_17042362` (sin `TEXTO`, invisible, pero `RESPONSIVE: "col-md-12"`) había quedado
      posicionado entre el título y `BTN_FILTROS` como efecto colateral de los movimientos de 6.3-6.6
      -- al ser `col-md-12` fuerza un salto de línea, así que los botones dejaban de compartir fila
      con el título (quedaban en la línea de abajo). Reposicionado con `mover_control` a su lugar
      original (después de la descripción, antes de `COLLAPSE_FILTROS`), restaurando título+4
      botones en la misma fila.
- [x] 6.10 Dentro del panel de filtros, a pedido del desarrollador: la barra de búsqueda pasa a ser
      el PRIMER campo (antes de "contenedor badges" y de "Código de tarea") y su `RESPONSIVE` cambia
      de `"col-md-4"` a `"col-12"` (ancho completo).

      Compilado y verificado en frío: orden raíz confirmado sin ningún `col-md-12` interpuesto entre
      título y botones, y orden del panel de filtros confirmado con la barra de búsqueda primera
      (`col-12`). Confirmado visualmente por el desarrollador en vivo ("perfecto") -- layout final
      aceptado.

- [x] 6.11 Bug detectado por el desarrollador después de la confirmación visual ("tengo un scroll
      que antes no tenia en mi contenedor principal de la pagina"): cada HTMLBOX "solo CSS" se
      renderiza con `margin: 0px 0px 15px 0` por defecto en su wrapper (mismo comportamiento que ya
      tenía, preexistente, `CSS_FILTROS_POPOVER`) -- haber creado DOS controles nuevos de este tipo
      (`CSS_BARRA_BUSQUEDA_KANBAN` de 1.1 + `CSS_ALTURA_HEADER_KANBAN` de 6.8) sumaba ~30px extra de
      alto de página (2x15px) sobre lo que ya existía antes de este change, alcanzando a superar la
      altura del viewport y disparando un scroll nuevo. Consolidados ambos `<style>` en un único
      control (`CSS_AJUSTES_MISTAREAS`, mismo ID real `170772588` que ya tenía
      `CSS_BARRA_BUSQUEDA_KANBAN`, solo renombrado); `CSS_ALTURA_HEADER_KANBAN` (`170772590`)
      eliminado con `eliminar_control`. Vuelve a quedar un solo control CSS nuevo (mismo overhead que
      ya toleraba el formulario antes de este change, igual que `CSS_FILTROS_POPOVER`).

      Compilado y verificado en frío que el control viejo desapareció y el nuevo contiene ambas
      reglas. **Pendiente de confirmación del desarrollador de que el scroll desapareció.**
