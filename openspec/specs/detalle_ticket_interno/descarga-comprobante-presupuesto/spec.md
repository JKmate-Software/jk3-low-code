# detalle_ticket_interno / descarga-comprobante-presupuesto Specification

## Purpose

Permite al equipo interno, desde el detalle de un ticket (`abm/detalleTicketInterno`), ver o
descargar el comprobante en PDF de cualquier presupuesto listado, sin depender de acceder a la
vista del cliente para hacerlo.

## Requirements

### Requirement: Botón de descarga en cada tarjeta de presupuesto
Cada tarjeta de presupuesto renderizada por `cargarPresupuesto()` en el control
`contenedor-presupuesto` de `abm/detalleTicketInterno` SHALL incluir un botón con clase
`icon-download`, independientemente del `ESTADO_PRESUPUESTO` del presupuesto (Pendiente de
aprobacion, Aprobado o Rechazado).

#### Scenario: Presupuesto listado con botón de descarga
- **WHEN** `recargarPresupuesto()` obtiene resultados de `PROC_GET_PRES_TICKET_PORTAL` y
  `cargarPresupuesto(datos)` renderiza una tarjeta para un presupuesto con `COD_TALONARIO` y
  `NRO_COMPROBANTE` no nulos
- **THEN** la tarjeta incluye un botón `icon-download` asociado a ese presupuesto puntual (mismo
  patrón que `abm/detalleTicket`: identificado por la clave `${COD_TALONARIO}_${NRO_COMPROBANTE}`)

### Requirement: Descarga del comprobante en PDF al hacer click
Al hacer click en el botón `icon-download` de un presupuesto, el sistema SHALL generar el
comprobante en PDF ejecutando en secuencia `insertTablaTempFiltroCompAdicional` (con
`COD_TALONARIO`, `NRO_COMPROBANTE` y un filtro generado) y `PROC_GET_FORMATO_COMPROBANTE` (con
`FILTRO_COMP` y `USA_SEMITEMPORAL: 1`), y despachar el resultado con `procesarDestinoReporte` para
abrir o descargar el PDF — el mismo flujo que usa `verFactura()` en `abm/detalleTicket`.

#### Scenario: Descarga exitosa del comprobante
- **WHEN** el usuario hace click en el botón `icon-download` de un presupuesto con
  `COD_TALONARIO`/`NRO_COMPROBANTE` válidos
- **THEN** `PROC_GET_FORMATO_COMPROBANTE` devuelve un resultado con `RESULTADO` distinto de `"0"` y
  `procesarDestinoReporte` abre/descarga el PDF del comprobante

#### Scenario: Error al generar el formato del comprobante
- **WHEN** `PROC_GET_FORMATO_COMPROBANTE` devuelve un resultado con `RESULTADO == "0"`
- **THEN** el sistema muestra el `MENSAJE_ERROR` recibido mediante `BSAlert` en lugar de intentar
  abrir el PDF

#### Scenario: Error de red al guardar el filtro temporal o al obtener el formato
- **WHEN** falla la llamada a `insertTablaTempFiltroCompAdicional` o a
  `PROC_GET_FORMATO_COMPROBANTE`
- **THEN** el sistema muestra un `BSAlert` de error indicando qué paso falló, sin intentar abrir
  ningún PDF
