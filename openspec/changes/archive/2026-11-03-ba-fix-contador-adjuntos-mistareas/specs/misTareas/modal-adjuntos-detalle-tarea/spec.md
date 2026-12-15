## MODIFIED Requirements

### Requirement: Contador de adjuntos sincronizado

El botón `#BUTTON_ADJ_ARCHIVOS` del modal principal SHALL mostrar un contador (`#adjuntos-contador`,
clase `.contador-adjuntos`) con la cantidad de adjuntos staged en la grilla de "nuevos a enviar"
(`CONTROL_FORM_17042422`) todavía no enviados con `BUTTON_ENVIAR`, SIN incluir los adjuntos ya
persistidos del ticket (`GET_ARCHIVO_ASIGNACION`, listados en `#contenedor-adjuntos-ticket` /
panel `CONTROL_FORM_17042421`). El contador SHALL actualizarse al agregar o quitar un adjunto
staged en el modal, sin esperar un round-trip al servidor, y SHALL volver a 0 después de cada envío
(la grilla de staging se limpia tras enviar).

#### Scenario: Abrir el modal con adjuntos ya persistidos y sin agregar nuevos
- **WHEN** el usuario abre `#modal-adjuntar-archivos-tarea` de una tarea que ya tiene adjuntos
  persistidos (`GET_ARCHIVO_ASIGNACION` devuelve resultados) y no agrega ningún adjunto nuevo
- **THEN** `#adjuntos-contador` muestra 0

#### Scenario: Agregar un adjunto en el modal (todavía no enviado)
- **WHEN** el usuario selecciona un archivo y presiona "Agregar" dentro del modal de adjuntos,
  habiendo N adjuntos staged previos (con o sin adjuntos ya persistidos del ticket)
- **THEN** `#adjuntos-contador` muestra N+1, sin esperar a enviar el mensaje

#### Scenario: Quitar un adjunto staged
- **WHEN** el usuario quita un adjunto de la grilla de staging (`CONTROL_FORM_17042422`), habiendo
  N adjuntos staged
- **THEN** `#adjuntos-contador` muestra N-1, sin verse afectado por la cantidad de adjuntos ya
  persistidos del ticket

#### Scenario: Enviar los adjuntos staged
- **WHEN** el usuario presiona `#BUTTON_ENVIAR` con adjuntos staged en el modal
- **THEN** cada adjunto se persiste vía `SET_ARCHIVO_ASIGNACION`, la grilla de staging se vacía, y
  `#adjuntos-contador` vuelve a 0
