## MODIFIED Requirements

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
