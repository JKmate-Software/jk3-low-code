# dimensionamiento-modal-derivar Specification

## Purpose

Asegura que los campos del modal "Derivar tarea" de `misTareas` tengan un ancho proporcional a su
contenido y una presentación visual consistente con el resto de los modales del formulario.

## Requirements

### Requirement: Ancho proporcional de los selects del modal Derivar tarea
Los controles `#selTipoDerivar` (`170422496`) y `#selDesDerivar` (`170422493`), dentro de
`#modal-derivar` (`170422490`), SHALL tener un `RESPONSIVE` con clases Bootstrap proporcionales a su
contenido (no `col-12` cada uno ocupando el 100% del ancho del modal), configurado exclusivamente
vía la propiedad `RESPONSIVE`, nunca con estilos en línea ni anchos fijos.

#### Scenario: Selects de Tipo y Desarrollador no ocupan todo el ancho del modal
- **WHEN** el usuario abre `#modal-derivar` desde el detalle de una tarea
- **THEN** `#selTipoDerivar` y `#selDesDerivar` se muestran con un ancho acorde a su contenido
  (por ejemplo, uno junto al otro en la misma fila), sin extenderse innecesariamente al 100% del
  ancho del modal

### Requirement: Consistencia visual del modal Derivar tarea
El modal `#modal-derivar` SHALL mantener un espaciado y alineación de labels consistente con los
demás modales del formulario `misTareas` (por ejemplo `#modal-editar-desc`, `#modal-agenda-tarea`).

#### Scenario: Presentación visual acorde al resto de los modales del formulario
- **WHEN** el usuario abre `#modal-derivar`
- **THEN** el espaciado entre campos y la alineación de sus labels es consistente con la de otros
  modales del formulario `misTareas`, sin elementos pegados a los bordes del modal

### Requirement: Espaciado vertical entre el campo Nombre y la fila de selects
El espacio vertical entre `#nombreAsigDerivar` y la fila de `#selTipoDerivar`/`#selDesDerivar` SHALL
ser el espaciado estándar entre campos del formulario, sin un hueco vacío desproporcionado.

#### Scenario: Sin espacio vacío excesivo entre Nombre y los selects
- **WHEN** el usuario abre `#modal-derivar`
- **THEN** el espacio entre el campo "Nombre" y la fila de selects "Tipo"/"Desarrollador a solicitar"
  es equivalente al espaciado entre cualquier otro par de campos consecutivos del modal, no un hueco
  vacío notoriamente mayor

### Requirement: Altura de los selects acorde a un dropdown estándar
`#selTipoDerivar` y `#selDesDerivar` SHALL mostrarse como un dropdown compacto de una sola línea
(comportamiento estándar de un `<select>`), no como un listbox expandido que muestra múltiples
opciones simultáneamente sin que el usuario haya desplegado el control.

#### Scenario: Los selects no ocupan una altura desproporcionada en reposo
- **WHEN** el usuario abre `#modal-derivar` y no interactuó todavía con `#selTipoDerivar` ni
  `#selDesDerivar`
- **THEN** ambos controles se muestran con la altura estándar de un campo de formulario de una sola
  línea, no como una caja alta que lista varias opciones

### Requirement: Label real del campo de texto libre del modal
El control `#txtNotaDerivar` (`170422494`) SHALL tener como label "Descripción", reflejando que el
campo se usa para la descripción de la derivación.

#### Scenario: El textarea muestra el label Descripción
- **WHEN** el usuario abre `#modal-derivar`
- **THEN** el campo de texto libre debajo de los selects muestra el label "Descripción" (no "Motivo"
  ni ningún otro texto)

### Requirement: Indicador visual de campos obligatorios en el modal Derivar tarea
Los labels de los campos obligatorios de `#modal-derivar` (`#nombreAsigDerivar`, `#selTipoDerivar`,
`#selDesDerivar`, `#txtNotaDerivar`) SHALL mostrar un asterisco rojo que indique que el campo es
obligatorio.

#### Scenario: Todos los campos obligatorios muestran asterisco rojo
- **WHEN** el usuario abre `#modal-derivar`
- **THEN** los labels de "Nombre", "Tipo", "Desarrollador a solicitar" y "Descripción" muestran un
  asterisco rojo junto al texto del label
