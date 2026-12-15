## MODIFIED Requirements

### Requirement: Envío de la cotización interna
Al presionar "Enviar" con los campos obligatorios completos (cantidad de horas y usuario destino),
el sistema SHALL invocar `PROC_INS_MEN_TICKET_PORTAL` con `P_ES_COTIZACION_INTERNA = 1` (el único
caso en que ese parámetro vale `1`) y, en una sola operación:
1. Insertar un mensaje interno en el ticket con el texto: `"El usuario: [usuario_actual] cargó una
   cotización por [cantidad de horas] hs. Cotizado a valor hora: [Sí/No]. Se envía al usuario
   [usuario_destino] para enviar presupuesto al cliente."`, marcado con `ES_COTIZACION_INTERNA = 1`.
2. Guardar el texto de "Descripción de cotización" como `PEDIDO_NORMALIZADO` del ticket.
3. Reasignar el ticket al usuario destino elegido (pasa a ser el `ASIGNADO_A`/`usuario-asignado`
   del ticket).

#### Scenario: Envío exitoso
- **WHEN** el usuario completa cantidad de horas, usuario destino y presiona "Enviar"
- **THEN** el ticket queda con un mensaje interno nuevo con el formato indicado y
  `ES_COTIZACION_INTERNA = 1`, su `PEDIDO_NORMALIZADO` actualizado con la descripción ingresada, y
  `usuario-asignado` mostrando al usuario destino elegido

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

## ADDED Requirements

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
