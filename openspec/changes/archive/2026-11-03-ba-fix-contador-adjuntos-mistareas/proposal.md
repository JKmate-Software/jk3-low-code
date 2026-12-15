**Tarea JKmate:** #6604 — Bug: contador de adjuntos suma tambien los ya cargados en el ticket

## Why

En `misTareas`, dentro de `#modal-adjuntar-archivos-tarea`, `#adjuntos-contador` suma tanto los
adjuntos nuevos cargados por el usuario (staged, todavía sin enviar) como los adjuntos ya
persistidos del ticket (`GET_ARCHIVO_ASIGNACION`). Esto infla el número mostrado: un usuario que
abre el modal de un ticket con adjuntos previos ve un contador mayor a cero sin haber agregado
nada, lo que no corresponde al propósito del contador (cuántos archivos va a enviar en esta
interacción).

## What Changes

- `#adjuntos-contador` deja de sumar los adjuntos ya persistidos (`GET_ARCHIVO_ASIGNACION`) y
  cuenta exclusivamente los adjuntos staged en la grilla de "nuevos a enviar", todavía no
  enviados con `BUTTON_ENVIAR`.
- Al enviar (`BUTTON_ENVIAR`), la grilla de staging se vacía y el contador vuelve a 0 (ya no se
  recalcula contra el total persistido, porque ese total deja de formar parte del conteo).
- No cambia el listado de adjuntos ya persistidos (`#contenedor-adjuntos-ticket` /
  `CONTROL_FORM_17042421`/grilla `CONTROL_FORM_17042422`) ni la lógica de carga/envío de adjuntos
  nuevos — solo el valor mostrado en el contador.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/modal-adjuntos-detalle-tarea`: el requirement "Contador de adjuntos sincronizado"
  cambia de contar persistidos + staged a contar únicamente los adjuntos staged (nuevos a
  enviar), excluyendo los ya persistidos del ticket.

## Impact

- Código/formulario afectado: formulario `misTareas` (JK3-ADA/Forms), evento(s) JS que calculan y
  actualizan `#adjuntos-contador` dentro de `#modal-adjuntar-archivos-tarea` (control
  `#BUTTON_ADJ_ARCHIVOS`, grilla de staging `CONTROL_FORM_17042422`, panel de adjuntos persistidos
  `CONTROL_FORM_17042421`).
- Tools MCP: no se agregan ni eliminan controles — el cambio es de lógica JS dentro de un evento ya
  existente, se edita el `.js` directo en `eventos/` (regla del repo para eventos ya existentes) y
  luego se corre `compilar_y_previsualizar`.
- Cambios de BD: sin cambios de esquema (no hay DDL ni INSERT directo involucrado).
- Dependencias nuevas: ninguna — no se usa ningún webservice/browser/reporte nuevo, el webservice
  `GET_ARCHIVO_ASIGNACION` ya está declarado en `dependencias/dependencias.json` del formulario.
