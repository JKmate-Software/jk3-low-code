# contactos-cobranza Specification

## Purpose

Registrar seguimientos de cobranza de un cliente desde la pestaña "Contactos de cobranza" de Consulta
General de Cliente, vincularlos a la agenda elegida e imprimirlos con el usuario que hizo cada gestión.

## Requirements

### Requirement: El reporte contactosCobranza muestra el usuario que registró cada gestión

Al imprimir desde "Contactos de cobranza" (botón `CONTROL_FORM_111746742`), el reporte `contactosCobranza`
SHALL mostrar en la columna "Usuario" el `ALIAS` devuelto por `PROC_GET_MENSAJESCLIE_X_CLIE` (usuario de
`MENSAJES_CLIENTES.COD_USUARIO`), y SHALL mostrar en el encabezado el nombre del cliente (`NOMBRE`). El
reporte es siempre de un único cliente.

#### Scenario: Columna Usuario con el usuario de la gestión

- **WHEN** el usuario imprime los contactos de cobranza de un cliente cuyos mensajes fueron grabados por
  distintos usuarios
- **THEN** cada fila muestra en "Usuario" el `ALIAS` del usuario que grabó ese mensaje, no el nombre del
  cliente

#### Scenario: Nombre del cliente en el encabezado

- **WHEN** el usuario imprime los contactos de cobranza de un cliente con al menos un mensaje
- **THEN** el encabezado del reporte muestra el `NOMBRE` del cliente una vez, debajo del título
  "Contactos de cobranza"

### Requirement: La agenda se ofrece para cualquier categoría de cobranza, incluida la de código 0

Al elegir una categoría en `CATEGORIA_CC`, el formulario SHALL cargar en `AGENDA_CC` las agendas que
devuelve `PROC_GET_AGENDA_EVENTOS_X_CAT` para esa categoría, también cuando `COD_CATEGORIA_MENSAJE` es
`0`. Al cambiar la categoría, SHALL limpiar la agenda elegida en `AGENDA_CC`.

#### Scenario: Categoría de cobranza con código 0

- **WHEN** el usuario elige en `CATEGORIA_CC` una categoría con `COD_CATEGORIA_MENSAJE = 0` que tiene
  agendas en `CAT_MENSAJE_AGENDA_EVENTOS`
- **THEN** `AGENDA_CC` lista las agendas que devuelve `PROC_GET_AGENDA_EVENTOS_X_CAT(0, <usuario>, <gestor>)`,
  cada una con su `NOMBRE` como texto, aunque la agenda no tenga `DESCRIPCION`

#### Scenario: Cliente con gestor de cobranza

- **WHEN** el cliente consultado tiene gestor asignado y el usuario elige la categoría de cobranza
- **THEN** `AGENDA_CC` lista las mismas agendas que para un cliente sin gestor, sin error al consultar
  `PROC_GET_AGENDA_EVENTOS_X_CAT`

#### Scenario: Cambio de categoría

- **WHEN** el usuario elige una agenda en `AGENDA_CC` y después cambia la categoría en `CATEGORIA_CC`
- **THEN** `AGENDA_CC` queda vacía y sus opciones corresponden a la categoría nueva

### Requirement: El seguimiento grabado con agenda queda vinculado a un evento

Al guardar un seguimiento con `BTN_GUARDAR_CC` eligiendo una agenda, el formulario SHALL enviar el
`COD_AGENDA` a `PROC_GRABAR_MENSAJE_EVENTO`, de modo que se cree el registro en `EVENTOS` de esa agenda y
`MENSAJES_CLIENTES.COD_EVENTO` quede con ese código.

#### Scenario: Guardar con agenda elegida

- **WHEN** el usuario elige la categoría de cobranza (código 0), una agenda en `AGENDA_CC`, escribe una
  observación y presiona Guardar
- **THEN** existe un registro nuevo en `EVENTOS` con `COD_AGENDA` igual a la agenda elegida y
  `COD_CLIENTE` igual al cliente, y el `MENSAJES_CLIENTES` nuevo tiene `COD_EVENTO` igual a ese evento

#### Scenario: Guardar sin agenda

- **WHEN** el usuario guarda un seguimiento sin elegir agenda
- **THEN** se graba el `MENSAJES_CLIENTES` con `COD_EVENTO` nulo y no se crea registro en `EVENTOS`

### Requirement: Fecha "Hasta" y hora del seguimiento

Al guardar con `BTN_GUARDAR_CC`, el formulario SHALL mandar `FECHA_HASTA` solo si `HASTA_CC` tiene
valor, nunca un valor inválido. Si `HORA_CC` tiene valor, SHALL combinarla con la fecha de `HASTA_CC` (o
con la fecha del día si `HASTA_CC` está vacío) en `FECHA_HORA_AGENDA`, y con `HASTA_CC` en `FECHA_HASTA`.

#### Scenario: Guardar sin fecha Hasta

- **WHEN** el usuario guarda un seguimiento con `HASTA_CC` vacío
- **THEN** `PROC_GRABAR_MENSAJE_EVENTO` no recibe `FECHA_HASTA` (no llega `"Invalid date"`) y el
  seguimiento se graba

#### Scenario: Guardar con fecha Hasta y hora

- **WHEN** el usuario guarda con agenda, `HASTA_CC` = 15/11/2026 y `HORA_CC` = 10:30
- **THEN** `EVENTOS.FECHA_HASTA` y `MENSAJES_CLIENTES.FECHA_HORA_AGENDA` quedan en 2026-11-15 10:30

#### Scenario: Guardar con hora y sin fecha Hasta

- **WHEN** el usuario guarda con `HASTA_CC` vacío y `HORA_CC` = 10:30
- **THEN** `MENSAJES_CLIENTES.FECHA_HORA_AGENDA` queda en la fecha del día a las 10:30 y no se manda
  `FECHA_HASTA`
