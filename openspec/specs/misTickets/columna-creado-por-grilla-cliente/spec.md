# columna-creado-por-grilla-cliente Specification

## Purpose

Permite que el cliente, desde la vista cliente del formulario `misTickets`, identifique quién de
su empresa creó cada ticket listado en la grilla, sin tener que abrir el detalle de cada uno.

## Requirements

### Requirement: Columna "Responsable" en grilla de misTickets (vista cliente)
La grilla de tickets de la vista cliente del formulario `170421172-misTickets` (`abm/misTickets`)
SHALL mostrar una columna "Responsable" con el contacto (`RECLAMOS.CONTACTO`) que creó cada ticket
listado.

El webservice `DATASET_SQL` que ejecuta el procedure `PROC_GET_TICKETS_CLIENTE_PORTAL` SHALL
incluir en su `RETURNS` el contacto que creó el ticket, y la grilla SHALL mapear esa columna sin
permitir su edición.

#### Scenario: Ticket con contacto registrado
- **WHEN** el cliente abre la vista cliente de `misTickets` y la grilla carga los tickets vía
  `PROC_GET_TICKETS_CLIENTE_PORTAL`
- **THEN** cada fila de la grilla muestra en la columna "Responsable" el valor de
  `RECLAMOS.CONTACTO` correspondiente a ese ticket

#### Scenario: Columna es de solo lectura
- **WHEN** el cliente visualiza la grilla de `misTickets`
- **THEN** la columna "Responsable" no admite edición ni se envía como parámetro de entrada en
  ningún evento de actualización de la grilla

#### Scenario: Resto de columnas sin cambios
- **WHEN** se agrega la columna "Responsable" a la grilla
- **THEN** las columnas existentes (`COD_RECLAMO`, `TITULO_TICKET`, `TIPO_TICKET`, `ESTADO`,
  `PRIORIDAD`, `FECHA_ULTIMA_ACTUALIZACION`, `FECHA_CREACION`) siguen mostrando los mismos valores
  que antes del cambio
