# recarga-adjuntos-modal-tras-subir Specification

## Purpose

Mantiene el listado de "Archivos adjuntos" visible dentro del detalle de tarea de `abm/misTareas`
sincronizado con la base inmediatamente después de subir un adjunto, sin obligar al usuario a cerrar
y reabrir la modal para verlo.

## Requirements

### Requirement: Recarga del listado de adjuntos tras un alta exitosa
Cuando el usuario presiona `#BUTTON_ENVIAR` en `#modal-adjuntar-archivos-tarea` y el guardado de los
adjuntos staged contra `SET_ARCHIVO_ASIGNACION` responde exitoso, el sistema SHALL volver a invocar
`GET_ARCHIVO_ASIGNACION` y repintar con su resultado el listado de "Archivos adjuntos" del detalle de
tarea (panel `CONTROL_FORM_17042421`), sin cerrar ni reabrir `#modal-detalle-tarea` ni
`#modal-adjuntar-archivos-tarea`.

#### Scenario: Subir un adjunto refresca el listado sin cerrar la modal
- **WHEN** el usuario sube uno o más adjuntos desde `#modal-adjuntar-archivos-tarea` y
  `#BUTTON_ENVIAR` responde exitoso
- **THEN** se vuelve a llamar a `GET_ARCHIVO_ASIGNACION` y el panel `CONTROL_FORM_17042421` queda
  repintado con el adjunto recién subido, con la modal todavía abierta

#### Scenario: Un alta fallida no dispara la recarga del listado
- **WHEN** el guardado contra `SET_ARCHIVO_ASIGNACION` responde con error
- **THEN** el sistema NO vuelve a invocar `GET_ARCHIVO_ASIGNACION` ni repinta el listado de adjuntos
