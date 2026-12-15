# consulta_reasignaciones_saldos/consulta-reasignaciones-saldos-favor Specification

## Purpose

Permitir consultar, exportar e imprimir el historial de reasignaciones de saldos a favor entre clientes,
filtrando por período, usuario y cliente.

## Requirements

### Requirement: Filtros de la consulta
El formulario `abm/consulta_reasignaciones_saldos` SHALL ofrecer los filtros `FECHA_DESDE` y `FECHA_HASTA`
(obligatorios), `COD_USUARIO_FILTRO` (SELECT 2 con buscador, cargado completo desde `Get_Usuarios`, que arranca en
"Todos"; opcional) y cliente (`CODIGO_CLIENTE` /
`NOMBRE_CLIENTE` con búsqueda por el browser `BrowserGetClientesXParam`, opcional). Usuario y cliente son
combinables entre sí.

#### Scenario: Falta una fecha
- **WHEN** el usuario presiona Consultar (`BTN_CONSULTAR`) sin `FECHA_DESDE` o sin `FECHA_HASTA`
- **THEN** se muestra un aviso con `BSAlert` indicando la fecha faltante y no se llama al webservice

#### Scenario: Fecha desde posterior a fecha hasta
- **WHEN** `FECHA_DESDE` es mayor que `FECHA_HASTA`
- **THEN** se muestra un aviso con `BSAlert` y no se llama al webservice

#### Scenario: Filtro por cliente
- **WHEN** se selecciona un cliente con el browser y se consulta
- **THEN** la grilla muestra solo las reasignaciones donde ese cliente es origen o destino

#### Scenario: Filtro por usuario
- **WHEN** se selecciona un usuario y se consulta
- **THEN** la grilla muestra solo las reasignaciones hechas por ese usuario

### Requirement: Grilla del historial
Al consultar, el formulario SHALL llenar `GRILLA_HISTORIAL` con el resultado del webservice
`PROC_LIST_HIST_REASIG_SALDOS`, ordenado por fecha/hora descendente, mostrando: fecha/hora, usuario
(nombre), movimiento de fondos (`COD_MOVIMIENTO_FONDO`), comprobante (talonario y número), cliente origen
(código y nombre), cliente destino (código y nombre), monto y saldo. El rango de fechas incluye el día
completo de `FECHA_HASTA`.

#### Scenario: Consulta con resultados
- **WHEN** hay reasignaciones dentro del rango y filtros
- **THEN** la grilla muestra una fila por reasignación con todas las columnas descritas

#### Scenario: Reasignación hecha el último día del rango
- **WHEN** una reasignación se hizo a las 18:00 del día `FECHA_HASTA`
- **THEN** aparece en el resultado

#### Scenario: Consulta sin resultados
- **WHEN** no hay reasignaciones para los filtros
- **THEN** la grilla queda vacía y se informa con `BSAlert` que no hay datos

### Requirement: Exportar a Excel
El botón `BTN_EXPORTAR_EXCEL` SHALL generar un archivo Excel `historial_reasignaciones_saldos.xlsx` con el
resultado de `PROC_LIST_HIST_REASIG_SALDOS` para los mismos filtros validados que la consulta, con las
mismas columnas que la grilla, de modo que el archivo contenga los mismos datos que la grilla.

#### Scenario: Exportación con filtros válidos
- **WHEN** el usuario presiona Exportar con fechas cargadas
- **THEN** se descarga un archivo Excel con las reasignaciones que cumplen los filtros

#### Scenario: Exportación sin fechas
- **WHEN** falta alguna fecha obligatoria
- **THEN** se muestra el mismo aviso que en Consultar y no se exporta

### Requirement: Imprimir el movimiento de fondos
El botón `BTN_IMPRIMIR_MOVIMIENTO` SHALL llamar al webservice `PROC_GET_FORMATO_COMPROBANTE` con el
`COD_MOVIMIENTO_FONDO` de la fila seleccionada en `GRILLA_HISTORIAL` y abrir el reporte devuelto con
`ReporteJKMT.stimulsoft(REPORTE_JK3, JSON.parse(JSON_PARAMETROS), '', false)`.

#### Scenario: Fila seleccionada con formato configurado
- **WHEN** hay una fila seleccionada y `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 1`
- **THEN** se abre el reporte del movimiento de fondos

#### Scenario: Sin fila seleccionada
- **WHEN** el usuario presiona Imprimir sin fila seleccionada
- **THEN** se muestra un aviso con `BSAlert` y no se llama al webservice

#### Scenario: Formato no configurado
- **WHEN** `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 0`
- **THEN** se muestra `MENSAJE_ERROR` con `BSAlert` y no se abre ningún reporte
