# detalle_ticket_interno/asociar-factura-ticket Specification

## Purpose

Permite, desde `detalleTicketInterno`, vincular una Factura ya emitida en otro lugar del sistema a
un ticket interno y cerrarlo automáticamente como facturado, sin pasos manuales fuera del formulario.

## Requirements

### Requirement: Visibilidad del botón Asociar Factura

El botón "Asociar Factura" del formulario `detalleTicketInterno` SHALL mostrarse únicamente cuando
el usuario autenticado (`_usuario.COD_USUARIO`) tiene `USUARIOS.PERMITE_FACTURAR = 1` y el ticket no
está en un resultado con `ESTADOS_RECLAMOS.FINALIZADO = 1` (mismo criterio de
`estadoActual.ticketFinalizado` ya usado por el panel de presupuesto). El chequeo de permiso SHALL
reutilizar la respuesta ya obtenida de `PROC_GET_USUARIOS_PRESUPUESTAN` en el `onLoad` del
formulario — el webservice no se vuelve a invocar para este chequeo.

#### Scenario: Usuario con permiso ve el botón en un ticket abierto
- **WHEN** `_usuario.COD_USUARIO` tiene `PERMITE_FACTURAR = 1` en la fila que le corresponde dentro
  de la respuesta de `PROC_GET_USUARIOS_PRESUPUESTAN`, y el ticket cargado no está en un resultado
  finalizado
- **THEN** el botón "Asociar Factura" se muestra

#### Scenario: Usuario sin permiso no ve el botón
- **WHEN** `_usuario.COD_USUARIO` no aparece con `PERMITE_FACTURAR = 1` en la respuesta de
  `PROC_GET_USUARIOS_PRESUPUESTAN`
- **THEN** el botón "Asociar Factura" permanece oculto, incluso si el ticket está abierto

#### Scenario: Ticket ya finalizado oculta el botón
- **WHEN** el ticket cargado está en un resultado con `ESTADOS_RECLAMOS.FINALIZADO = 1` (incluido el
  caso de ya estar en el resultado "FACTURADO")
- **THEN** el botón "Asociar Factura" permanece oculto, aunque el usuario tenga permiso

### Requirement: Búsqueda del comprobante a asociar

Al presionar "Asociar Factura" (`abrirBrowserAsociarFactura()`), el sistema SHALL mostrar primero el
modal `modal-buscar-factura` para que el usuario ingrese el número de comprobante
(`TB_NRO_COMPROBANTE_FACTURA`), ya que el Browser `BrowserComprobantesXNro` exige ese número como
parámetro de entrada (`NRO_COMPROBANTE_ENTRA`, match exacto contra `COMPROBANTES.NRO_COMPROBANTE`) y
no lo solicita por su cuenta. Al confirmar ese modal (`buscarComprobanteFactura()`), el sistema SHALL
abrir `BrowserComprobantesXNro` con `{ NRO_COMPROBANTE_ENTRA: <número ingresado> }`. El formulario no
SHALL ofrecer ninguna vía para emitir un comprobante nuevo desde este flujo.

#### Scenario: Búsqueda por número de comprobante
- **WHEN** el usuario presiona "Asociar Factura", ingresa un número de comprobante en
  `modal-buscar-factura` y confirma
- **THEN** `BrowserComprobantesXNro` recibe `NRO_COMPROBANTE_ENTRA` con ese número y devuelve los
  comprobantes (`COD_TALONARIO`, `NRO_COMPROBANTE`, `COD_TIPO_COMPROBANTE`, `DESCRIPCION_COMP`, entre
  otros) que matchean exacto

#### Scenario: Cancelar la búsqueda sin ingresar número
- **WHEN** el usuario presiona "Asociar Factura" y cierra `modal-buscar-factura` (botón
  `btn-cancelar-buscar-factura`) sin ingresar un número
- **THEN** el modal se cierra y `BrowserComprobantesXNro` no se abre

### Requirement: Asociación del comprobante y cierre como facturado

Al confirmar un comprobante seleccionado, el sistema SHALL invocar el webservice
`PROC_ASOCIAR_FACTURA_TICKET` con el ticket, el comprobante elegido (`COD_TALONARIO` +
`NRO_COMPROBANTE`) y el usuario actual. El procedure SHALL:
- Rechazar la asociación si el comprobante no es de tipo "Factura"
  (`TIPOS_COMPROBANTES.TIPO_COMPROBANTE <> 'Factura'`).
- Rechazar la asociación si el ticket ya está en un resultado con `ESTADOS_RECLAMOS.FINALIZADO = 1`.
- Rechazar la asociación si el usuario no tiene `USUARIOS.PERMITE_FACTURAR = 1` (validación
  server-side, independiente del gate de visibilidad del botón).
- Insertar el vínculo en `RECLAMOS_COMPROBANTES` (`COD_TALONARIO`, `NRO_COMPROBANTE`,
  `COD_RECLAMO`).
- Llevar el ticket al resultado existente `RESULTADOS_RECLAMOS.COD_RESULTADO_RECLAMO = 16`
  ("FACTURADO") insertando la fila correspondiente en `DET_RECLAMOS_CLIENTES`. No SHALL crearse
  ningún resultado o estado nuevo para este flujo.
- Devolver el contrato `RESULTADO`/`MENSAJE_ERROR` indicando éxito o el motivo del rechazo.

#### Scenario: Asociación exitosa de una Factura válida
- **WHEN** el usuario con permiso confirma un comprobante de tipo "Factura" sobre un ticket no
  finalizado
- **THEN** `PROC_ASOCIAR_FACTURA_TICKET` inserta el vínculo en `RECLAMOS_COMPROBANTES`, inserta en
  `DET_RECLAMOS_CLIENTES` con `COD_RESULTADO_RECLAMO = 16`, y devuelve `RESULTADO = 1`

#### Scenario: Rechazo por tipo de comprobante inválido
- **WHEN** el comprobante elegido no es de tipo "Factura" (por ejemplo, un Presupuesto)
- **THEN** `PROC_ASOCIAR_FACTURA_TICKET` devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` explicando
  que el comprobante no es una Factura, y no inserta ningún registro

#### Scenario: Rechazo por ticket ya finalizado
- **WHEN** el ticket ya está en un resultado con `ESTADOS_RECLAMOS.FINALIZADO = 1` al momento de
  confirmar la asociación (por ejemplo, se cerró en otra pestaña mientras el usuario elegía el
  comprobante)
- **THEN** `PROC_ASOCIAR_FACTURA_TICKET` devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` explicando
  que el ticket ya está cerrado, y no inserta ningún registro

#### Scenario: Rechazo por falta de permiso server-side
- **WHEN** se invoca `PROC_ASOCIAR_FACTURA_TICKET` para un usuario sin `PERMITE_FACTURAR = 1`
- **THEN** el procedure devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` de permiso insuficiente, y no
  inserta ningún registro

### Requirement: Registro de mensaje interno de la asociación

Toda asociación exitosa SHALL dejar un mensaje interno visible como burbuja de chat en el hilo
principal de `detalleTicketInterno` (no solo como separador de cambio de estado), indicando el
número de comprobante asociado, el usuario que realizó la acción y la fecha/hora.
`PROC_ASOCIAR_FACTURA_TICKET` SHALL insertar este mensaje en una fila de `DET_RECLAMOS_CLIENTES` con
el mismo `COD_RESULTADO_RECLAMO` que la fila que aplica la transición a "FACTURADO" (sin disparar una
segunda transición de estado), para que `PROC_GET_HITOS_TICKET_PORTAL` la clasifique como `TIPO_HITO
= 'MENSAJE'` y no como `CAMBIO_ESTADO`.

#### Scenario: Mensaje interno tras asociar
- **WHEN** `PROC_ASOCIAR_FACTURA_TICKET` asocia exitosamente un comprobante
- **THEN** queda insertado un mensaje interno (`MENSAJES_CLIENTES` + `DET_RECLAMOS_CLIENTES`) con el
  número de comprobante, el alias del usuario que lo asoció y la fecha/hora de la operación, y se
  renderiza como burbuja de chat (`construirMensaje`/`TIPO_HITO = 'MENSAJE'`), distinto del separador
  de sistema "Estado cambiado de X a Finalizado" que deja la fila de transición de resultado
