# conversion-llamada-observaciones Specification

## Purpose

Que las observaciones cargadas al registrar una llamada de call center de funeraria no se pierdan al
convertirla en servicio de sepelio: quedan en el servicio y como mensaje del servicio.

## Requirements

### Requirement: Observaciones de la llamada en el servicio de sepelio
Al convertir una llamada en servicio de sepelio, `PROC_LLAMADA_A_SERVICIO_SEP` (webservice
`Insertar_Llamada_a_Ser_Sep`) SHALL copiar `CALL_CENTER_LLAMADAS.OBERSVACIONES` a
`SERVICIO_SEPELIO.OBSERVACIONES` del servicio creado, cuando la observación tiene texto.

#### Scenario: Llamada con observaciones
- **WHEN** se convierte una llamada cuyo `CALL_CENTER_LLAMADAS.OBERSVACIONES` tiene texto (cargado en
  `txtObsCli` de `abm/llamada_dat_per`)
- **THEN** el `SERVICIO_SEPELIO` creado tiene en `OBSERVACIONES` el mismo texto, sin prefijos ni
  recortes

#### Scenario: Llamada sin observaciones
- **WHEN** se convierte una llamada cuyo `CALL_CENTER_LLAMADAS.OBERSVACIONES` es NULL, vacío o solo
  espacios
- **THEN** `SERVICIO_SEPELIO.OBSERVACIONES` queda como lo deja hoy la conversión (NULL) y la conversión
  termina igual que antes del cambio

### Requirement: Observaciones de la llamada como mensaje del servicio
Al convertir una llamada con observaciones, `PROC_LLAMADA_A_SERVICIO_SEP` SHALL registrar un mensaje
del servicio con `PROC_AGREGAR_MENSAJE` (fuente `SERVICIO_SEPELIO`, clave `COD_SERVICIO_SEPELIO`) con el
texto `OBSERVACIONES DE LA LLAMADA: ` seguido de la observación y la categoría de la macro `ALTSERVSEP`,
para que lo muestre `consulta_serv_sepelio` (`PROC_GET_MSJ_SERV_SEP`).

#### Scenario: Mensaje de observaciones registrado
- **WHEN** se convierte una llamada cuyo `CALL_CENTER_LLAMADAS.OBERSVACIONES` tiene texto
- **THEN** el servicio tiene dos mensajes nuevos de `PROC_AGREGAR_MENSAJE`: `ALTA DE LA SOLICITUD WEB: <código>`
  y `OBSERVACIONES DE LA LLAMADA: <observación>`, este último registrado después del de alta, con el
  mismo usuario (`CALL_CENTER_LLAMADAS.COD_USUARIO`) y con `COD_CATEGORIA_MENSAJE` = valor de la macro
  `ALTSERVSEP` ("ALTA SERVICIO SEPELIO")

#### Scenario: Mensaje visible en la consulta del servicio
- **WHEN** se abre el servicio convertido en `abm/consulta_serv_sepelio` (webservice `Get_Mens_Ser_Sep`)
- **THEN** el mensaje `OBSERVACIONES DE LA LLAMADA: <observación>` aparece en la lista de mensajes del
  servicio

#### Scenario: Sin observaciones no hay mensaje extra
- **WHEN** se convierte una llamada cuyo `CALL_CENTER_LLAMADAS.OBERSVACIONES` es NULL, vacío o solo
  espacios
- **THEN** solo se registra el mensaje `ALTA DE LA SOLICITUD WEB: <código>`, como hasta ahora

### Requirement: Resto de la conversión sin cambios
El cambio SHALL mantener la firma de `PROC_LLAMADA_A_SERVICIO_SEP` (9 entradas, 5 salidas) y todo el
comportamiento vigente en PLENITUD_TEST: artículos con moneda/cotización, contratos, mensajes
`ALTSERVSEP` en `MENSAJES_CLIENTES`, baja de afiliado y recálculo de cuota, coberturas, descuentos y
acciones del servicio.

#### Scenario: Conversión con contrato y servicio social
- **WHEN** se convierte una llamada que usa contrato de previsión o servicio social, con o sin
  observaciones
- **THEN** `SERVICIO_SEPELIO_ARTICULOS`, `SERVICIOS_SEPELIOS_CONTRATOS`, `SERVICIO_SEPELIO_ENTIDADES`,
  `MENSAJES_CLIENTES` y las acciones de `PROC_CREAR_ACCIONES_X_SERV_SEP` quedan igual que con la versión
  anterior del procedure, y `COD_ERROR` es NULL
