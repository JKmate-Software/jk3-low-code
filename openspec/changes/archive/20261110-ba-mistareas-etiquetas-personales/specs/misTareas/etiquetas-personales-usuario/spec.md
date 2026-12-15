## Purpose

Permite que cada desarrollador cree, liste y elimine etiquetas de texto propias (no compartidas) en
`abm/misTareas`, con un color opcional restringido a la paleta de `badge-*` ya vigente, para organizar
su propio tablero sin afectar lo que ven otros usuarios.

## ADDED Requirements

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

#### Scenario: Intento de alta sin nombre
- **WHEN** el usuario hace click en "Crear etiqueta" con el input de nombre vacío
- **THEN** se muestra un `BSNotify` de validación y no se ejecuta ninguna llamada al webservice de alta

#### Scenario: Alta con nombre completo
- **WHEN** el usuario completa el nombre y hace click en "Crear etiqueta"
- **THEN** se invoca el webservice de alta con el nombre ingresado

### Requirement: Selector de color restringido a la paleta de badges existente
El modal "Etiquetas" SHALL mostrar un selector (círculo) por cada clase `badge-*` ya definida en
`plantilla.css` de la Plantilla "Portal de Tickets" (crítica, ámbar, azul, amarillo, rojo, verde,
morado — 7 en total), más un círculo adicional "sin color" (marcado con "✕"), sin agregar ningún
otro color. El círculo "sin color" SHALL estar preseleccionado por defecto; el usuario selecciona
como máximo una opción por etiqueta (un color o "sin color"), marcada visualmente con un check (o,
en el caso de "sin color", con el resaltado del círculo ya seleccionado).

#### Scenario: Cantidad de opciones disponibles
- **WHEN** el usuario abre el modal "Etiquetas"
- **THEN** ve exactamente 7 círculos de color más el círculo "sin color" (8 en total), con "sin
  color" marcado por defecto

#### Scenario: Selección de un color
- **WHEN** el usuario hace click en uno de los círculos de color
- **THEN** ese círculo queda marcado con un check y los demás (incluido "sin color") quedan sin marcar

#### Scenario: Alta sin color
- **WHEN** el usuario crea una etiqueta sin cambiar la selección por defecto ("sin color")
- **THEN** la etiqueta se crea con color vacío/null y se renderiza en el listado sin clase `badge-*`

### Requirement: Listado de etiquetas propias con eliminación inline
El modal "Etiquetas" SHALL mostrar únicamente las etiquetas creadas por el usuario autenticado
(filtradas por `COD_USUARIO` de sesión), cada una renderizada como badge con la clase `badge-*`
correspondiente a su color (o sin clase de color si no tiene). Cada etiqueta del listado SHALL incluir
un control para eliminarla que invoca el webservice de baja y la quita del listado sin recargar el
formulario.

#### Scenario: Aislamiento por usuario
- **WHEN** dos usuarios distintos tienen etiquetas propias creadas
- **THEN** cada uno ve en su modal únicamente las etiquetas que él mismo creó

#### Scenario: Alta visible sin recargar
- **WHEN** el usuario crea una etiqueta nueva
- **THEN** la etiqueta aparece en el listado inferior del modal sin recargar el formulario

#### Scenario: Baja de una etiqueta
- **WHEN** el usuario hace click en el control "x" de una etiqueta de su listado
- **THEN** se invoca el webservice de baja para esa etiqueta y, al finalizar con éxito, la etiqueta
  desaparece del listado sin recargar el formulario

### Requirement: Clases de texto plano por color de badge
La Plantilla "Portal de Tickets" SHALL definir (o corregir, si ya existe con otro valor) una clase
`.text-<color>` por cada clase `badge-*` vigente (`.text-critica`, `.text-ambar`, `.text-azul`,
`.text-amarillo`, `.text-rojo`, `.text-verde`, `.text-morado`), donde el color de texto de
`.text-<color>` SHALL ser idéntico al valor de la propiedad `color` (texto) de su `.badge-<color>`
correspondiente — no a su `background`. Las clases `.text-critica`/`.text-morado` ya existentes
(usadas por `ESTILOS_PRIORIDAD` en `plantilla.js`) se corrigen a este valor en vez de crear un
prefijo `.texto-*` separado.

#### Scenario: Color de texto coincide con el color del badge
- **WHEN** se compara el valor de color de `.text-azul` con el valor de la propiedad `color` de
  `.badge-azul`
- **THEN** ambos valores son idénticos
