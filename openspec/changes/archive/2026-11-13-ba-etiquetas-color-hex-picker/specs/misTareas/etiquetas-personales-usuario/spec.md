## ADDED Requirements

### Requirement: Selector de color hexadecimal libre con texto auto-derivado
El modal "Etiquetas" SHALL mostrar únicamente dos opciones en el selector de color: el círculo "sin
color" (marcado con "✕") y un ícono de paleta. El círculo "sin color" SHALL estar preseleccionado por
defecto. El sistema SHALL NOT ofrecer ningún círculo de color predefinido (`badge-*`).

Click en el ícono de paleta SHALL abrir un popover de Bootstrap con un color picker de cuadro
saturación/luminosidad más una barra de matiz (hue), sin control de opacidad/alpha, que permite
elegir el color de FONDO del badge como un valor hexadecimal libre (ej. `#ffcc00`).

El sistema SHALL definir una función JS compartida que, dado un hex de fondo, derive el hex de texto
a aplicar: mismo matiz (H) y saturación (S) que el fondo en HSL, con la luminosidad (L) desplazada
para dar contraste — más oscuro si el fondo es claro, más claro si el fondo es oscuro. Esa función
SHALL reutilizarse desde todos los puntos de render de etiquetas del formulario (listado del modal
"Etiquetas", detalle de tarea, picker de asignación de etiqueta, filtro de etiquetas, columna de
etiquetas del Kanban). El color de texto derivado SHALL NOT persistirse en la base — se calcula
siempre en el cliente a partir del hex de fondo guardado.

Al confirmar un color en el popover, el ícono de paleta SHALL mostrar como preview el fondo elegido
con el texto ya derivado, antes de guardar la etiqueta.

El sistema SHALL validar que el valor ingresado/elegido sea un hexadecimal válido (`#rgb` o
`#rrggbb`) antes de invocar el webservice de alta; si no lo es, SHALL mostrar una notificación
(`BSNotify`) de error y SHALL NOT invocar el webservice de alta.

#### Scenario: Opciones disponibles en el selector
- **WHEN** el usuario abre el modal "Etiquetas"
- **THEN** ve únicamente el círculo "sin color" (preseleccionado) y el ícono de paleta, sin ningún
  círculo de color predefinido

#### Scenario: Abrir el picker de color
- **WHEN** el usuario hace click en el ícono de paleta
- **THEN** se abre un popover de Bootstrap con un cuadro de selección saturación/luminosidad y una
  barra de matiz, sin control de opacidad

#### Scenario: Elegir un color de fondo actualiza el preview
- **WHEN** el usuario elige un color en el cuadro sat/luz o en la barra de matiz y confirma
- **THEN** el ícono de paleta muestra ese color como fondo, con el texto ya pintado en el color
  derivado (mismo H/S, L desplazada para contraste)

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

## MODIFIED Requirements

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

## REMOVED Requirements

### Requirement: Selector de color restringido a la paleta de badges existente
**Reason**: Se reemplaza por un picker hexadecimal libre de fondo con texto auto-derivado (ver
requirement "Selector de color hexadecimal libre con texto auto-derivado"); el selector deja de
limitarse a los 7 colores predefinidos de `plantilla.css`.
**Migration**: Ningún punto del formulario debe seguir ofreciendo los círculos `badge-*`
predefinidos como opción de color; el único selector válido es "sin color" + el ícono de paleta.

### Requirement: Clases de texto plano por color de badge
**Reason**: El color de texto ya no se define vía clases CSS fijas por nombre de color
(`.text-<color>`) porque el color de fondo ahora es un hexadecimal libre elegido por el usuario, no
uno de los 7 colores predefinidos de `plantilla.css`. El color de texto se deriva en el momento desde
ese hexadecimal con la función JS compartida (ver requirement "Selector de color hexadecimal libre
con texto auto-derivado").
**Migration**: Ningún punto de render debe seguir generando o referenciando clases `.text-<color>`
para pintar etiquetas; todos pasan a usar `style="color: <hex-derivado>"` inline. Las clases
`.text-critica`/`.text-morado` usadas por `ESTILOS_PRIORIDAD` en `plantilla.js` (prioridad de tarea,
no etiquetas) quedan fuera de alcance de este cambio y no se tocan.
