# consulta-mostrador-servicios-sociales Specification

## Purpose

Define cuándo debe mostrarse el botón "Consulta Mostrador Serv. Soc." del formulario Llamadas Datos
Personales (`llamada_dat_per`) y qué debe pasar al presionarlo, para que abra la consulta del cliente
en servicios sociales en vez de no responder.

## Requirements

### Requirement: Visibilidad del botón según tipo de servicio

El sistema SHALL mostrar el `div.consultaMostrador` (que contiene el botón "Consulta Mostrador Serv.
Soc.") únicamente cuando el tipo de servicio seleccionado en `DDLTIPSER` corresponde a Previsión
(`ES_PREVISION == 1` en la respuesta de `Get_Tipo_Servicio`), y SHALL mantenerlo oculto
(`class="d-none"`) para cualquier otro tipo de servicio.

#### Scenario: Tipo de servicio Previsión muestra el botón
- **WHEN** el usuario selecciona en `DDLTIPSER` un tipo de servicio cuya consulta a
  `Get_Tipo_Servicio` devuelve `ES_PREVISION == 1`
- **THEN** el `div.consultaMostrador` pierde la clase `d-none` y el botón "Consulta Mostrador Serv.
  Soc." queda visible
- **AND** el `div.consultaCliente` (botón "Consulta de Cliente") pasa a ocultarse con `d-none`

#### Scenario: Tipo de servicio distinto de Previsión mantiene el botón oculto
- **WHEN** el usuario selecciona en `DDLTIPSER` un tipo de servicio cuya consulta a
  `Get_Tipo_Servicio` devuelve `ES_PREVISION` distinto de `1` (prenecesidad, convenio, protegidos u
  otro)
- **THEN** el `div.consultaMostrador` conserva o recupera la clase `d-none`
- **AND** el `div.consultaCliente` queda visible (sin `d-none`)

### Requirement: Apertura de la consulta al presionar el botón

El sistema SHALL, al presionar el botón "Consulta Mostrador Serv. Soc." (`onclick="consultaMostrador
(event)"`), abrir el modal `#MODAL_CLIENTE` con el iframe `#frameCliente` apuntando a
`/abm/ConsultaMostradorServiciosSociales`, pasándole el cliente activo (`COD_CLIENTE_SS`, cuando sea
mayor a 0) de forma que el formulario destino lo reciba correctamente.

`#MODAL_CLIENTE` SHALL estar declarado al nivel raíz del árbol de controles del formulario (sin
contenedor padre), no anidado dentro de otro control de tipo modal — un modal anidado dentro de otro
modal que permanece cerrado hereda su `display:none` y nunca se vuelve visible aunque se le aplique
`.modal()`/`.modal("show")`.

#### Scenario: Click con cliente ya buscado
- **WHEN** el usuario presiona el botón "Consulta Mostrador Serv. Soc." estando `COD_CLIENTE_SS > 0`
  (ya se buscó un cliente antes en el formulario)
- **THEN** se abre el modal `#MODAL_CLIENTE` con el título "Consulta Mostrador Serv. Soc."
- **AND** el iframe `#frameCliente` carga `/abm/ConsultaMostradorServiciosSociales` mostrando los
  datos del cliente activo (`COD_CLIENTE_SS`)

#### Scenario: Click sin cliente buscado todavía
- **WHEN** el usuario presiona el botón "Consulta Mostrador Serv. Soc." estando `COD_CLIENTE_SS` igual
  a 0 (todavía no se buscó ningún cliente)
- **THEN** se abre el modal `#MODAL_CLIENTE` con el título "Consulta Mostrador Serv. Soc."
- **AND** el iframe `#frameCliente` carga `/abm/ConsultaMostradorServiciosSociales` sin un cliente
  preseleccionado
