**Tarea JKmate:** #6920 — Placeholder de adjuntos en textarea de comentario (detalleTicket/Interno, misTareas)

## Why

El textarea de comentario de `detalleTicket`, `detalleTicketInterno` y `misTareas` ya soporta pegar
adjuntos con Ctrl+V (ver `detalle_ticket/pegar-imagen-portapapeles-comentario`,
`detalle_ticket_interno/pegar-imagen-portapapeles-comentario` y
`misTareas/pegar-imagen-portapapeles-comentario`), pero el placeholder visible no lo menciona — en
`detalleTicket`/`detalleTicketInterno` dice solo "Escribí tu respuesta o consulta..." y en
`misTareas` el control de comentario interno no tiene ningún placeholder configurado. El usuario no
se entera de la funcionalidad por el texto del control.

## What Changes

- Unificar el placeholder de los 4 textarea de comentario listados en Impact con un mismo texto que
  mantenga la idea original y agregue la mención a pegar adjuntos con Ctrl+V: "Escribí tu consulta o
  pegá adjuntos (Ctrl+V)..." (49 caracteres — la columna `PLACEHOLDER` tiene límite de 50).
- En `misTareas` (control `textarea-comentario`, hoy sin `PLACEHOLDER`), configurar ese mismo texto
  por primera vez.

## Capabilities

### New Capabilities

- `detalle_ticket/placeholder-adjuntos-comentario`: placeholder del textarea de comentario de
  `detalleTicket` menciona que se pueden pegar adjuntos con Ctrl+V.
- `detalle_ticket_interno/placeholder-adjuntos-comentario`: placeholder de los textarea de
  comentario (al cliente e interno) de `detalleTicketInterno` menciona que se pueden pegar adjuntos
  con Ctrl+V.
- `misTareas/placeholder-adjuntos-comentario`: el textarea de comentario interno de `misTareas`
  pasa a tener placeholder, mencionando que se pueden pegar adjuntos con Ctrl+V.

### Modified Capabilities

(ninguna — no se modifica el comportamiento de pegado ya cubierto por
`pegar-imagen-portapapeles-comentario` en los tres formularios, solo el texto del placeholder)

## Impact

- Código/formulario afectado:
  - `JK3-ADA/Forms/170421168-detalleTicket/`: control `textarea-comentario`
    (`COD_PROCESO_SISTEMA_CONTROL` 17042347), propiedad `PLACEHOLDER`.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/`: control `textarea-comentario`
    (`COD_PROCESO_SISTEMA_CONTROL` 17042346, comentario al cliente) y control
    `textarea-comentario-interno` (`COD_PROCESO_SISTEMA_CONTROL` 17042348, comentario interno),
    propiedad `PLACEHOLDER` en ambos.
  - `JK3-ADA/Forms/170421183-misTareas/`: control `textarea-comentario`
    (`COD_PROCESO_SISTEMA_CONTROL` 17042389, comentario interno), propiedad `PLACEHOLDER`
    (actualmente vacía).
- Tools MCP: `modificar_control` (propiedad `PLACEHOLDER`) en los 4 controles, seguido de
  `compilar_y_previsualizar` en cada uno de los 3 formularios.
- Cambios de BD: sin cambios de esquema (solo propiedad de control vía MCP).
- Dependencias nuevas: ninguna — no agrega webservice/browser/reporte a `dependencias.json`.
