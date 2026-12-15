# chat-unificado-comentarios-detalle Specification

## Purpose

Unifica el ingreso de comentarios internos y el hilo de chat del modal de detalle de tarea de
`abm/misTareas` en una sola sección, eliminando el panel redundante de "Comentario interno".

## Requirements

### Requirement: Comentario integrado en la sección de chat

El modal `#modal-detalle-tarea` SHALL dejar de mostrar el panel `CONTROL_FORM_17042380`
("Comentario interno") como card independiente. El campo de texto `#textarea-comentario` y los
botones `#BUTTON_ADJ_ARCHIVOS`/`#BUTTON_ENVIAR` SHALL ubicarse dentro de la misma sección donde se
renderiza el hilo (`#contenedor-mensajes`, dentro del panel `CONTROL_FORM_17042384`), de forma que
escribir y ver mensajes ocurra en un único bloque visual.

#### Scenario: Abrir el detalle de una tarea
- **WHEN** se abre `#modal-detalle-tarea` para una tarea
- **THEN** no existe ningún card/panel separado titulado "Comentario interno"; el compositor de
  texto y el hilo de mensajes (`#contenedor-mensajes`) aparecen juntos en la misma sección

#### Scenario: Enviar un mensaje desde la sección unificada
- **WHEN** el usuario escribe texto en `#textarea-comentario` y presiona `#BUTTON_ENVIAR`
- **THEN** el mensaje se inserta vía `PROC_INSERT_MENSAJES_ASIGNACION` y aparece en
  `#contenedor-mensajes` sin recargar ningún panel separado
