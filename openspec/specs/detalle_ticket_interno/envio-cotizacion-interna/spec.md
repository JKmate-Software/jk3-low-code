# envio-cotizacion-interna Specification

## Purpose

Permite a cualquier usuario interno pedirle formalmente una cotización a un usuario habilitado
para presupuestar, dejando registrado el pedido en el propio ticket y reasignándolo a quien debe
cotizarlo.

## Requirements

### Requirement: Botón "Enviar Cotización Interna"
`abm/detalleTicketInterno` SHALL mostrar un botón "Enviar Cotización Interna" dentro del panel
`detalle_ticket_interno/panel-cotizaciones-internas` (debajo de "Presupuesto asociado"), y NO entre
los controles del chat general de hitos. Al hacer click, abre una modal con los siguientes campos:
- Cantidad de horas (numérico).
- Cotización a valor hora (checkbox).
- Usuario destino: un select con los usuarios que tienen `PUEDE_PRESUPUESTAR = 1`.
- Descripción de cotización (text area).
- Botón "Enviar".

#### Scenario: Apertura de la modal
- **WHEN** el usuario hace click en "Enviar Cotización Interna"
- **THEN** se abre la modal con los campos vacíos, salvo "Descripción de cotización"

#### Scenario: Botón ya no aparece en el chat general
- **WHEN** un usuario interno abre `abm/detalleTicketInterno`
- **THEN** el botón "Enviar Cotización Interna" se muestra en el panel "Cotizaciones internas"
  (debajo de "Presupuesto asociado") y no entre los controles del chat general de hitos

### Requirement: Precarga de la descripción con el pedido normalizado actual
El campo "Descripción de cotización" SHALL precargarse con el `PEDIDO_NORMALIZADO` actual del
ticket (el mismo texto que ya se muestra en `#prev-pedido`), cuando el ticket ya tiene uno cargado.

#### Scenario: Ticket con pedido normalizado ya cargado
- **WHEN** se abre la modal de "Enviar Cotización Interna" para un ticket cuyo
  `PEDIDO_NORMALIZADO` no es nulo/vacío
- **THEN** el campo "Descripción de cotización" aparece precargado con ese texto

#### Scenario: Ticket sin pedido normalizado
- **WHEN** se abre la modal de "Enviar Cotización Interna" para un ticket sin `PEDIDO_NORMALIZADO`
- **THEN** el campo "Descripción de cotización" aparece vacío

### Requirement: Selector de usuario destino limitado a quienes pueden presupuestar
El select "Usuario destino" de la modal SHALL listar únicamente usuarios con
`PUEDE_PRESUPUESTAR = 1`.

#### Scenario: Listado de usuarios destino
- **WHEN** se abre la modal de "Enviar Cotización Interna"
- **THEN** el select "Usuario destino" solo ofrece usuarios cuyo `PUEDE_PRESUPUESTAR` es `1`

### Requirement: Envío de la cotización interna
Al presionar "Enviar" con los campos obligatorios completos (cantidad de horas y usuario destino),
el sistema SHALL, en una sola operación:
1. Insertar un único hito en el ticket (no dos, como en el comportamiento anterior), con el texto
   final en formato Markdown: un encabezado "Descripción" seguido de la descripción cargada por el
   usuario, y a continuación los datos de la cotización (horas, si es a valor hora, usuario
   destino) integrados en el mismo texto.
2. Guardar el texto de "Descripción de cotización" como `PEDIDO_NORMALIZADO` del ticket.
3. Reasignar el ticket al usuario destino elegido (pasa a ser el `ASIGNADO_A`/`usuario-asignado`
   del ticket).
4. Marcar el hito insertado como correspondiente a una cotización interna, de forma que
   `PROC_GET_HITOS_TICKET_PORTAL` pueda distinguirlo de un mensaje interno común (ver
   `detalle_ticket_interno/color-hito-cotizacion-interna`).

El flujo de inserción de un mensaje interno común (originado en el chat general, no en el modal de
cotización interna) no cambia: sigue insertando un único hito de tipo `MENSAJE` sin el formato ni la
marca de cotización interna.

#### Scenario: Envío exitoso
- **WHEN** el usuario completa cantidad de horas, usuario destino y presiona "Enviar"
- **THEN** el ticket queda con un único hito nuevo (marcado como cotización interna), con el texto
  en Markdown ("## Descripción" + la descripción ingresada + los datos de horas/valor hora/usuario
  destino), su `PEDIDO_NORMALIZADO` actualizado con la descripción ingresada, y `usuario-asignado`
  mostrando al usuario destino elegido

#### Scenario: "Cotizado a valor hora" marcado
- **WHEN** el usuario tilda "Cotización a valor hora" antes de enviar
- **THEN** el hito generado indica "Cotizado a valor hora: Sí" dentro de su texto Markdown

#### Scenario: "Cotizado a valor hora" sin marcar
- **WHEN** el usuario deja "Cotización a valor hora" sin tildar
- **THEN** el hito generado indica "Cotizado a valor hora: No" dentro de su texto Markdown

#### Scenario: Falta cantidad de horas o usuario destino
- **WHEN** el usuario presiona "Enviar" sin cargar cantidad de horas o sin elegir usuario destino
- **THEN** el sistema no envía nada y muestra un aviso pidiendo completar el campo faltante

#### Scenario: Error al enviar
- **WHEN** la invocación al procedure que registra el hito devuelve `OK <> 1` (o falla la llamada de
  red)
- **THEN** el sistema muestra el `ERROR_MSG` recibido (o un aviso de error de red) mediante
  `BSAlert`, sin cerrar la modal ni perder los datos cargados

#### Scenario: Mensaje interno común no se ve afectado
- **WHEN** un usuario interno envía un mensaje interno común desde el chat general (no desde el
  modal de cotización interna)
- **THEN** se inserta un único hito de tipo `MENSAJE` igual que antes de este cambio, sin formato
  Markdown forzado ni marca de cotización interna

### Requirement: Exclusividad del envío de cotización interna
`PROC_INS_MEN_TICKET_PORTAL` SHALL marcar un mensaje con `ES_COTIZACION_INTERNA = 1` únicamente
cuando recibe `P_ES_COTIZACION_INTERNA = 1` explícito -- nunca por la sola presencia de
`P_COD_USUARIO_DESTINO`/`P_MENSAJE` no nulos, ya que esos mismos parámetros también se usan para
reasignar el ticket y dejar comentarios desde otros flujos (p. ej. el guardado general de edición)
que no deben generar una cotización interna.

#### Scenario: Otro flujo reasigna el ticket sin pedir cotización
- **WHEN** cualquier invocador de `PROC_INS_MEN_TICKET_PORTAL` envía `P_COD_USUARIO_DESTINO` y
  `P_MENSAJE` no nulos pero omite `P_ES_COTIZACION_INTERNA` (o lo envía en `0`)
- **THEN** el mensaje insertado queda con `ES_COTIZACION_INTERNA = 0`
