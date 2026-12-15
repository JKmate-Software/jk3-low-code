## Purpose

Permite a cualquier usuario interno pedirle formalmente una cotización a un usuario habilitado
para presupuestar, dejando registrado el pedido en el propio ticket y reasignándolo a quien debe
cotizarlo.

## ADDED Requirements

### Requirement: Botón "Enviar Cotización Interna"
`abm/detalleTicketInterno` SHALL mostrar un botón "Enviar Cotización Interna" que, al hacer click,
abre una modal con los siguientes campos:
- Cantidad de horas (numérico).
- Cotización a valor hora (checkbox).
- Usuario destino: un select con los usuarios que tienen `PUEDE_PRESUPUESTAR = 1`.
- Descripción de cotización (text area).
- Botón "Enviar".

#### Scenario: Apertura de la modal
- **WHEN** el usuario hace click en "Enviar Cotización Interna"
- **THEN** se abre la modal con los campos vacíos, salvo "Descripción de cotización"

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
1. Insertar un mensaje interno en el ticket con el texto: `"El usuario: [usuario_actual] cargó una
   cotización por [cantidad de horas] hs. Cotizado a valor hora: [Sí/No]. Se envía al usuario
   [usuario_destino] para enviar presupuesto al cliente."`
2. Guardar el texto de "Descripción de cotización" como `PEDIDO_NORMALIZADO` del ticket.
3. Reasignar el ticket al usuario destino elegido (pasa a ser el `ASIGNADO_A`/`usuario-asignado`
   del ticket).

#### Scenario: Envío exitoso
- **WHEN** el usuario completa cantidad de horas, usuario destino y presiona "Enviar"
- **THEN** el ticket queda con un mensaje interno nuevo con el formato indicado, su
  `PEDIDO_NORMALIZADO` actualizado con la descripción ingresada, y `usuario-asignado` mostrando al
  usuario destino elegido

#### Scenario: "Cotizado a valor hora" marcado
- **WHEN** el usuario tilda "Cotización a valor hora" antes de enviar
- **THEN** el mensaje interno generado dice "Cotizado a valor hora: Sí"

#### Scenario: "Cotizado a valor hora" sin marcar
- **WHEN** el usuario deja "Cotización a valor hora" sin tildar
- **THEN** el mensaje interno generado dice "Cotizado a valor hora: No"

#### Scenario: Falta cantidad de horas o usuario destino
- **WHEN** el usuario presiona "Enviar" sin cargar cantidad de horas o sin elegir usuario destino
- **THEN** el sistema no envía nada y muestra un aviso pidiendo completar el campo faltante

#### Scenario: Error al enviar
- **WHEN** la invocación al procedure que registra el mensaje interno devuelve `OK <> 1` (o falla
  la llamada de red)
- **THEN** el sistema muestra el `ERROR_MSG` recibido (o un aviso de error de red) mediante
  `BSAlert`, sin cerrar la modal ni perder los datos cargados
