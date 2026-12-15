# etiquetas-personales-usuario Specification

## Purpose

Permite que cada desarrollador cree, liste y elimine etiquetas de texto propias (no compartidas) en
`abm/misTareas`, con un color opcional restringido a la paleta de `badge-*` ya vigente, para organizar
su propio tablero sin afectar lo que ven otros usuarios.

## Requirements

### Requirement: Scroll contenido y buscador en el listado de etiquetas

El modal "Etiquetas" (`#modal-etiquetas`) SHALL contener el scroll vertical del listado de etiquetas
dentro de `#CONTENEDOR_ETIQUETAS` (`max-height: 50vh`, `overflow-y: auto`), con `.modal-body` en
`overflow: hidden`, de forma que el modal no crezca indefinidamente al haber muchas etiquetas. El
modal SHALL incluir, debajo de la línea separadora existente y arriba de `#CONTENEDOR_ETIQUETAS`, un
input de búsqueda con el mismo estilo que los demás buscadores del sistema (ícono de lupa de fondo)
que filtre por JS, en el cliente, las etiquetas visibles dentro de `#CONTENEDOR_ETIQUETAS` a medida
que el usuario tipea, sin invocar ningún webservice adicional.

#### Scenario: Scroll contenido con muchas etiquetas

- **WHEN** el usuario abre `#modal-etiquetas` y tiene más etiquetas de las que entran en `50vh`
- **THEN** el scroll aparece dentro de `#CONTENEDOR_ETIQUETAS` y el modal `#modal-etiquetas` no crece
  más allá de su tamaño definido

#### Scenario: Filtrado en tiempo real por nombre

- **WHEN** el usuario tipea un texto en el nuevo input de búsqueda del modal "Etiquetas"
- **THEN** las etiquetas de `#CONTENEDOR_ETIQUETAS` cuyo nombre no coincide con el texto tipeado se
  ocultan en tiempo real, sin recargar el modal ni invocar ningún webservice

### Requirement: Botón "Etiquetas" en la barra superior
La barra superior de `abm/misTareas` SHALL incluir un control de tipo botón, junto a los botones
existentes (filtros, refrescar), que al hacer click abre el modal de gestión de etiquetas.

#### Scenario: Botón visible junto a los demás controles de la barra
- **WHEN** el usuario abre `abm/misTareas`
- **THEN** el botón "Etiquetas" aparece en la barra superior, en el mismo contenedor que los botones
  de filtros y refrescar

#### Scenario: Click abre el modal
- **WHEN** el usuario hace click en el botón "Etiquetas"
- **THEN** se abre el modal "Etiquetas" con el listado actual de sus propias etiquetas

### Requirement: Validación de nombre obligatorio al crear
El modal "Etiquetas" SHALL exigir un nombre no vacío antes de invocar el webservice de alta; si el
campo nombre está vacío, el sistema SHALL mostrar una notificación (`BSNotify`) indicando que el
campo es obligatorio y SHALL NOT invocar el webservice de alta.

El procedure `PROC_INS_ETIQUETA_TAREAS` SHALL rechazar el alta si ya existe, de forma global (sin
importar qué usuario la creó), una etiqueta con el mismo nombre, devolviendo `RESULTADO = 0` y
`MENSAJE_ERROR` descriptivo (contrato `RESULTADO`/`MENSAJE_ERROR` ya vigente en el procedure). Si
`crearEtiquetaPersonal()` recibe esa respuesta, SHALL mostrar el error con `BSNotify` (tipo error) —
no con `BSAlert` — y SHALL NOT dar de alta la etiqueta duplicada.

Al hacer click en `BTN_CREAR_ETIQUETA_CLICK`, el sistema SHALL deshabilitar ese botón de inmediato y
SHALL volver a habilitarlo al recibir la respuesta del webservice de alta (tanto en el callback de
éxito como en el de error), de forma que no pueda dispararse un segundo alta mientras la primera
está en curso.

#### Scenario: Intento de alta sin nombre
- **WHEN** el usuario hace click en "Crear etiqueta" con el input de nombre vacío
- **THEN** se muestra un `BSNotify` de validación y no se ejecuta ninguna llamada al webservice de alta

#### Scenario: Alta con nombre completo
- **WHEN** el usuario completa el nombre y hace click en "Crear etiqueta"
- **THEN** se invoca el webservice de alta con el nombre ingresado

#### Scenario: Alta con nombre ya existente
- **WHEN** el usuario completa el nombre de una etiqueta que ya existe entre todas las etiquetas
  existentes (de cualquier usuario) y hace click en "Crear etiqueta"
- **THEN** `PROC_INS_ETIQUETA_TAREAS` devuelve `RESULTADO = 0` con `MENSAJE_ERROR` descriptivo,
  `crearEtiquetaPersonal()` muestra ese mensaje con `BSNotify` (tipo error) y la etiqueta duplicada
  no se crea

#### Scenario: Alta con nombre ya existente perteneciente a otro usuario
- **WHEN** el usuario completa el nombre de una etiqueta que ya fue creada previamente por otro
  usuario distinto (no entre sus propias etiquetas) y hace click en "Crear etiqueta"
- **THEN** `PROC_INS_ETIQUETA_TAREAS` igualmente devuelve `RESULTADO = 0` con `MENSAJE_ERROR`
  descriptivo, porque la validación de duplicado es global y no se limita a las etiquetas del
  usuario que intenta crearla

#### Scenario: Botón deshabilitado durante la llamada al webservice
- **WHEN** el usuario hace click en `BTN_CREAR_ETIQUETA_CLICK`
- **THEN** el botón queda deshabilitado de inmediato y permanece así hasta que el webservice de alta
  responde

#### Scenario: Botón rehabilitado tras alta exitosa
- **WHEN** el webservice de alta responde con éxito
- **THEN** `BTN_CREAR_ETIQUETA_CLICK` vuelve a habilitarse

#### Scenario: Botón rehabilitado tras error (duplicado, validación o red)
- **WHEN** el webservice de alta responde con un error (nombre duplicado, hexadecimal inválido, u
  otro error de red/servidor)
- **THEN** `BTN_CREAR_ETIQUETA_CLICK` vuelve a habilitarse y no queda bloqueado permanentemente

#### Scenario: Doble click no dispara dos altas
- **WHEN** el usuario hace doble click en `BTN_CREAR_ETIQUETA_CLICK` antes de que responda la primera
  llamada
- **THEN** solo se invoca una vez el webservice de alta, porque el botón ya quedó deshabilitado tras
  el primer click

### Requirement: Selector de color hexadecimal libre con texto auto-derivado
El modal "Etiquetas" SHALL mostrar, en `SELECTOR_COLOR_ETIQUETA`, en este orden: el círculo "sin
color" (marcado con "✕", preseleccionado por defecto), 8 círculos de color predeterminados
(`.circulo-color-etiqueta`, hex fijos elegidos por el desarrollador, con gama variada y legible
sobre fondo claro/oscuro) y el ícono de paleta libre.

Click en un círculo predeterminado SHALL seleccionarlo (clase `seleccionado`, excluyente con el
círculo "sin color" y con el ícono de paleta) y SHALL guardar su hex fijo en
`#INPUT_COLOR_ETIQUETA`, con el mismo efecto que si ese mismo hex se hubiera elegido desde la
paleta libre: el sistema SHALL NOT enviar ni persistir ningún valor distinto de un hexadecimal de
fondo para `P_COLOR`.

Click en el ícono de paleta SHALL abrir un popover de Bootstrap con un color picker de cuadro
saturación/luminosidad más una barra de matiz (hue), sin control de opacidad/alpha, que permite
elegir el color de FONDO del badge como un valor hexadecimal libre (ej. `#ffcc00`).

El sistema SHALL definir una función JS compartida que, dado un hex de fondo, derive el hex de texto
a aplicar: mismo matiz (H) y saturación (S) que el fondo en HSL, con la luminosidad (L) desplazada
para dar contraste — más oscuro si el fondo es claro, más claro si el fondo es oscuro. El
desplazamiento de L SHALL asegurar contraste perceptible incluso en los extremos de la escala de
luminosidad (fondos muy oscuros o muy claros): un fondo muy oscuro SHALL derivar un texto claramente
claro (no un gris oscuro de bajo contraste), y un fondo muy claro SHALL derivar un texto claramente
oscuro, sin cambiar el H/S del fondo. Esa función SHALL reutilizarse desde todos los puntos de render
de etiquetas del formulario (listado del modal "Etiquetas", detalle de tarea, picker de asignación de
etiqueta, filtro de etiquetas, columna de etiquetas del Kanban), incluyendo el preview que se arma al
seleccionar un círculo predeterminado o un color de la paleta libre. El color de texto derivado SHALL
NOT persistirse en la base — se calcula siempre en el cliente a partir del hex de fondo guardado.

Al confirmar un color en el popover de paleta libre, o al hacer click en un círculo predeterminado,
el sistema SHALL mostrar como preview el fondo elegido con el texto ya derivado (en el ícono de
paleta cuando el color viene del popover; en el propio círculo seleccionado, cuando el color viene
de un círculo predeterminado), antes de guardar la etiqueta.

El sistema SHALL validar que el valor a guardar sea un hexadecimal válido (`#rgb` o `#rrggbb`) antes
de invocar el webservice de alta; si no lo es, SHALL mostrar una notificación (`BSNotify`) de error y
SHALL NOT invocar el webservice de alta.

#### Scenario: Opciones disponibles en el selector
- **WHEN** el usuario abre el modal "Etiquetas"
- **THEN** ve, en orden, el círculo "sin color" (preseleccionado), 8 círculos de color predeterminado
  y el ícono de paleta

#### Scenario: Seleccionar un círculo de color predeterminado
- **WHEN** el usuario hace click en uno de los 8 círculos de `SELECTOR_COLOR_ETIQUETA`
- **THEN** ese círculo queda marcado como seleccionado, el círculo "sin color" y el ícono de paleta
  quedan sin selección, y `#INPUT_COLOR_ETIQUETA` toma el hex fijo de ese círculo

#### Scenario: Alta con un color predeterminado
- **WHEN** el usuario crea una etiqueta con un círculo de color predeterminado seleccionado
- **THEN** se invoca el webservice de alta con `P_COLOR` igual al hexadecimal fijo de ese círculo,
  igual que si ese mismo hex se hubiera elegido desde la paleta libre

#### Scenario: Elegir un color predeterminado limpia la selección de la paleta libre
- **WHEN** el ícono de paleta tenía un color confirmado previamente y el usuario hace click en un
  círculo predeterminado
- **THEN** el ícono de paleta vuelve a su estado sin selección (sin `background-color`/`color`
  propios) y el círculo predeterminado clickeado queda como la selección vigente

#### Scenario: Abrir el picker de color
- **WHEN** el usuario hace click en el ícono de paleta
- **THEN** se abre un popover de Bootstrap con un cuadro de selección saturación/luminosidad y una
  barra de matiz, sin control de opacidad

#### Scenario: Elegir un color de fondo actualiza el preview
- **WHEN** el usuario elige un color en el cuadro sat/luz o en la barra de matiz y confirma
- **THEN** el ícono de paleta muestra ese color como fondo, con el texto ya pintado en el color
  derivado (mismo H/S, L desplazada para contraste), y ningún círculo predeterminado queda marcado
  como seleccionado

#### Scenario: Alta con color elegido
- **WHEN** el usuario crea una etiqueta con un color de fondo elegido en el picker
- **THEN** se invoca el webservice de alta con `P_COLOR` igual al hexadecimal de fondo elegido (ej.
  `#ffcc00`), sin enviar ni persistir ningún valor separado para el color de texto

#### Scenario: Alta sin color
- **WHEN** el usuario crea una etiqueta sin cambiar la selección por defecto ("sin color")
- **THEN** la etiqueta se crea con color vacío/null y se renderiza en el listado sin estilo de color
  aplicado

#### Scenario: Hexadecimal inválido rechazado
- **WHEN** el valor de color a guardar no es un hexadecimal válido
- **THEN** se muestra un `BSNotify` de error y no se ejecuta ninguna llamada al webservice de alta

#### Scenario: Contraste con fondo muy oscuro
- **WHEN** el usuario elige un fondo de etiqueta muy oscuro (ej. `#000000`)
- **THEN** el color de texto derivado por `derivarColorTextoEtiqueta` resulta claramente claro
  (contraste percibido notoriamente mayor que un gris oscuro), manteniendo el mismo H/S del fondo

#### Scenario: Contraste con fondo muy claro
- **WHEN** el usuario elige un fondo de etiqueta muy claro (ej. `#ffffff`)
- **THEN** el color de texto derivado por `derivarColorTextoEtiqueta` resulta claramente oscuro,
  manteniendo el mismo H/S del fondo

### Requirement: Listado de etiquetas propias con eliminación inline
El modal "Etiquetas" SHALL mostrar únicamente las etiquetas creadas por el usuario autenticado
(filtradas por `COD_USUARIO` de sesión), cada una renderizada como badge con estilo inline
`style="background-color: <hex>; color: <hex-derivado>"` cuando tiene color asignado (sin ese estilo
si no tiene color). Cada etiqueta del listado SHALL incluir un control para eliminarla que, antes de
invocar el webservice de baja, muestra un modal de confirmación (patrón estándar de confirmación ya
usado en el resto del sistema); solo si el usuario confirma se invoca el webservice de baja. Al
confirmarse la baja de una etiqueta:
- El webservice de baja SHALL dejar `COD_ETIQUETAS_PERSONALES` en `NULL` (tabla `ASIGNACION_JK3`) en
  todas las tareas que tenían esa etiqueta asignada, de modo que ninguna tarea quede referenciando una
  etiqueta ya eliminada.
- El sistema SHALL recargar automáticamente el listado/kanban de tareas (`recargarTareas()`), sin
  intervención manual del usuario, de forma que las tareas afectadas (o las que estaban filtradas por
  esa etiqueta) dejen de mostrarla o de aparecer según corresponda.
- La etiqueta eliminada SHALL desaparecer del listado del modal "Etiquetas" sin recargar el formulario.

Si el usuario cancela la confirmación, el sistema SHALL NOT invocar el webservice de baja y la
etiqueta SHALL permanecer sin cambios en el listado.

#### Scenario: Aislamiento por usuario
- **WHEN** dos usuarios distintos tienen etiquetas propias creadas
- **THEN** cada uno ve en su modal únicamente las etiquetas que él mismo creó

#### Scenario: Alta visible sin recargar
- **WHEN** el usuario crea una etiqueta nueva
- **THEN** la etiqueta aparece en el listado inferior del modal sin recargar el formulario, con el
  estilo inline `background-color`/`color` correspondiente a su hex de fondo

#### Scenario: Baja de una etiqueta
- **WHEN** el usuario hace click en el control "x" de una etiqueta de su listado
- **THEN** se invoca el webservice de baja para esa etiqueta y, al finalizar con éxito, la etiqueta
  desaparece del listado sin recargar el formulario

#### Scenario: Confirmación previa al eliminar
- **WHEN** el usuario hace click en el control "x" de una etiqueta de su listado
- **THEN** se muestra un modal de confirmación y NO se invoca el webservice de baja hasta que el
  usuario confirme

#### Scenario: Cancelar la confirmación no elimina la etiqueta
- **WHEN** el usuario hace click en "x" y luego cancela el modal de confirmación
- **THEN** no se invoca el webservice de baja y la etiqueta sigue visible en el listado sin cambios

#### Scenario: Confirmar la baja limpia las tareas asociadas
- **WHEN** el usuario confirma la eliminación de una etiqueta que tenía tareas asociadas
  (`COD_ETIQUETAS_PERSONALES` apuntando a esa etiqueta)
- **THEN** se invoca el webservice de baja, todas esas tareas quedan con `COD_ETIQUETAS_PERSONALES`
  en `NULL`, y la etiqueta desaparece del listado del modal sin recargar el formulario

#### Scenario: Confirmar la baja recarga el listado de tareas
- **WHEN** el usuario confirma la eliminación de una etiqueta
- **THEN** el listado/kanban de tareas se recarga automáticamente (`recargarTareas()`) sin que el
  usuario tenga que refrescar manualmente

#### Scenario: Tareas filtradas por la etiqueta eliminada dejan de verse
- **WHEN** el listado de tareas estaba filtrado por una etiqueta y el usuario confirma su eliminación
- **THEN** tras la recarga automática, las tareas que solo aparecían por ese filtro de etiqueta dejan
  de mostrarse

### Requirement: Panel contenedor en el selector de etiqueta
El modal `#modal-select-etiqueta` SHALL envolver la grilla `grillaSelEtiqueta` en un control
contenedor con clase `panel-sin-header` (mismo patrón que los paneles sin encabezado ya usados en
otras secciones de `abm/misTareas`, ej. `CONTROL_FORM_17042425`/`CONTROL_FORM_17042421`), sin
agregar ningún título ni encabezado visible a ese panel.

#### Scenario: Grilla contenida en el panel sin header
- **WHEN** el usuario abre `#modal-select-etiqueta` (click en el buscador de `#txtEtiquetaAEA`)
- **THEN** `grillaSelEtiqueta` queda renderizada dentro de un elemento con clase `panel-sin-header`
  y no se muestra ningún título de panel

### Requirement: Badge de color en la columna "nombre" del selector de etiqueta
La columna `NOMBRE` de `grillaSelEtiqueta` SHALL renderizar el nombre de cada etiqueta dentro de un
`<span class="badge">` con estilo inline `style="background-color: <hex>; color: <hex-derivado>"`
cuando la fila tiene color asignado (campo `COLOR`), calculando el hex de texto con la función
compartida de derivación. Si la fila no tiene color asignado, SHALL mostrarse como `<span
class="badge">` sin estilo de color inline.

#### Scenario: Etiqueta con color
- **WHEN** `grillaSelEtiqueta` lista una fila cuyo campo `COLOR` es `#2196f3`
- **THEN** la columna `NOMBRE` de esa fila muestra el nombre envuelto en `<span class="badge"
  style="background-color: #2196f3; color: <hex-derivado>">`

#### Scenario: Etiqueta sin color
- **WHEN** `grillaSelEtiqueta` lista una fila cuyo campo `COLOR` es nulo/vacío
- **THEN** la columna `NOMBRE` de esa fila muestra el nombre envuelto en `<span class="badge">`, sin
  estilo de color inline

### Requirement: Ubicación de la etiqueta en la kanban-card

La `kanban-card` SHALL mostrar, en la misma columna donde se muestra la fecha de compromiso,
inmediatamente debajo de esta, la PRIMERA etiqueta asociada a la tarea (según el orden de
asociación: la más antigua) y, si la tarea tiene más de una etiqueta asociada, un indicador "+N"
junto a esa primera etiqueta, donde N es la cantidad de etiquetas adicionales (total de etiquetas
asociadas menos 1). Si la tarea no tiene ninguna etiqueta asociada, esa columna SHALL mostrar
únicamente la fecha de compromiso (o nada, si tampoco corresponde mostrar fecha), sin dejar un
espacio en blanco reservado ni mostrar ningún indicador "+N".

#### Scenario: Tarea con etiqueta y fecha de compromiso
- **WHEN** se renderiza la `kanban-card` de una tarea con `FECHA_COMPROMISO` no nula y exactamente
  una etiqueta asociada
- **THEN** la columna de la fecha de compromiso muestra la fecha arriba y esa etiqueta debajo, sin
  ningún indicador "+N"

#### Scenario: Tarea sin etiqueta
- **WHEN** se renderiza la `kanban-card` de una tarea sin ninguna etiqueta asociada
- **THEN** la columna de la fecha de compromiso no muestra ninguna fila de etiqueta ni ningún
  indicador "+N"

#### Scenario: Tarea con una sola etiqueta
- **WHEN** se renderiza la `kanban-card` de una tarea con exactamente una etiqueta asociada
- **THEN** la columna de la fecha de compromiso muestra esa etiqueta, sin ningún indicador "+N"

#### Scenario: Tarea con varias etiquetas
- **WHEN** se renderiza la `kanban-card` de una tarea con 3 etiquetas asociadas
- **THEN** la columna de la fecha de compromiso muestra la primera etiqueta (la de asociación más
  antigua) seguida del indicador "+2"

### Requirement: Estilo de la etiqueta en la kanban-card
La etiqueta mostrada en la `kanban-card` (ver requirement "Ubicación de la etiqueta en la
kanban-card") SHALL dejar de usar clases CSS de color (`badge-<color>`/`text-<color>`) y SHALL
pintarse con estilo inline `style="color: <hex-fondo>"` usando directamente el hexadecimal de fondo
de `ETIQUETA_COLOR`, SIN pasar por la función de derivación — a diferencia de un badge con chip de
fondo propio (modal "Etiquetas", detalle de tarea, pickers de asignación/filtro), la kanban-card no
tiene ningún fondo coloreado detrás del texto/ícono, así que el color elegido por el usuario se usa
tal cual para el texto en vez de un color derivado por contraste. El ícono `<div
class="icon-tag"></div>` va ubicado a la izquierda del texto, ambos (ícono y texto) pintados con ese
mismo hex de fondo.

#### Scenario: Etiqueta con color en la kanban-card
- **WHEN** se renderiza la etiqueta de una tarea con `ETIQUETA_COLOR` igual a `#4caf50`
- **THEN** el texto de la etiqueta en la `kanban-card` se pinta con estilo inline `color: #4caf50`
  (el mismo hex de fondo, no con una clase `badge-*`/`text-*` ni con el color derivado), y antes del
  texto aparece `<div class="icon-tag"></div>` con ese mismo color

### Requirement: Etiqueta correcta en el modal de detalle de tarea

El modal de detalle de tarea SHALL mostrar, en la zona de etiquetas (reemplazo de
`#etiqueta-ticket`), TODAS las etiquetas asociadas a la tarea actualmente abierta, cada una como su
propio badge con nombre y color, y SHALL actualizar ese listado cada vez que se abre el detalle de
una tarea distinta — no debe persistir las etiquetas de una tarea previamente vista.

#### Scenario: Abrir detalle de dos tareas distintas con etiquetas distintas
- **WHEN** el usuario abre el detalle de la tarea A (con 2 etiquetas) y luego, sin recargar el
  formulario, abre el detalle de la tarea B (con una etiqueta diferente)
- **THEN** la zona de etiquetas muestra las 2 etiquetas de la tarea A al abrir su detalle, y la
  etiqueta de la tarea B al abrir el detalle de esta

#### Scenario: Tarea sin etiqueta
- **WHEN** el usuario abre el detalle de una tarea sin ninguna etiqueta asociada
- **THEN** la zona de etiquetas del modal de detalle queda oculta

### Requirement: Precarga de etiqueta en el modal de edición abierto desde el detalle

Cuando el modal de edición de tarea (`#modal-editar-desc`, función `abrirModalEdicion`) se abre
desde el modal de detalle de una tarea que tiene una o más etiquetas asociadas, el picker de
selección múltiple de etiquetas SHALL venir precargado con TODAS las etiquetas ya asociadas a esa
tarea, sin requerir que el usuario las vuelva a seleccionar.

#### Scenario: Edición de una tarea con etiqueta ya asignada
- **WHEN** el usuario abre el detalle de una tarea que tiene 2 etiquetas asociadas y luego abre su
  modal de edición
- **THEN** el picker de etiquetas aparece precargado con las 2 etiquetas ya asignadas a esa tarea

#### Scenario: Edición de una tarea sin etiqueta asignada
- **WHEN** el usuario abre el detalle de una tarea sin ninguna etiqueta asociada y luego abre su
  modal de edición
- **THEN** el picker de etiquetas aparece vacío
