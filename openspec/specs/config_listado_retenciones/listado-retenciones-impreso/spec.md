# listado-retenciones-impreso Specification

## Purpose

Define qué muestra el listado impreso de retenciones emitidas (botón `btnImprimir` de
`abm/config_listado_retenciones`, reporte `reporteConfigListadoRetenciones`) para que el usuario identifique
al proveedor de cada retención y lea completos los importes y totales.

## Requirements

### Requirement: Identificación del proveedor en el listado impreso
El reporte `reporteConfigListadoRetenciones` SHALL mostrar, en la cabecera del grupo de cada proveedor, el
texto "Proveedor: `{wsListRetenciones.CODIGO_PROVEEDOR}` - `{wsListRetenciones.RAZON_SOCIAL}`" y el CUIT
(`{wsListRetenciones.CUIT}`). Las filas de detalle MUST NOT repetir el código ni el CUIT del proveedor.

#### Scenario: Proveedor con nombre en la cabecera del grupo
- **WHEN** el usuario imprime con `btnImprimir` un período con retenciones (impuesto Gananciales, cómputo
  "A favor del Contribuyente") y `PROC_LIST_RETENCIONES` devuelve el proveedor 31, DIM TOLEDO S.R.L., CUIT
  30714215309
- **THEN** la cabecera de su grupo muestra "Proveedor: 31 - DIM TOLEDO S.R.L." y "CUIT: 30714215309", y sus
  filas de detalle muestran solo Fecha, Comprobante, Comprobante Pago, Total P., Base e Impuesto Retenido

#### Scenario: Razón social larga
- **WHEN** la razón social del proveedor tiene hasta 46 caracteres
- **THEN** se muestra completa en la cabecera del grupo, sin superponerse con el CUIT

### Requirement: Importes y título completos
El reporte SHALL mostrar completos los importes de Total P. (`TOTAL_PAGADO`), Base (`BASE_IMPONIBLE`) e
Impuesto Retenido (`RETENCION_GANANCIA`), por fila y en los totales por proveedor, por régimen y general,
para valores de hasta 14 caracteres formateados (p. ej. `345.396.005,69`). El título
(`{INFO_REPORTE.DESCRIPCION}`) SHALL mostrarse completo.

#### Scenario: Importe de cientos de millones
- **WHEN** una retención tiene `BASE_IMPONIBLE` 345.396.005,69 y `TOTAL_PAGADO` 52.090.500,00
- **THEN** ambos importes se leen completos en la fila y en los totales, sin cortar el primer dígito

#### Scenario: Título del reporte
- **WHEN** la descripción del reporte es "LISTADO DE RETENCIONES - COMPROBANTE COMPRAS/PAGOS"
- **THEN** el título se muestra completo en el encabezado

### Requirement: Totales por régimen y por proveedor correctamente rotulados
El pie del grupo de régimen (grupo interno, `{wsListRetenciones.REGIMEN}`) SHALL decir "Total Regimen:" y el
pie del grupo de proveedor (grupo externo, `{wsListRetenciones.CODIGO_PROVEEDOR}`) SHALL decir
"Total Proveedor:". Los importes de cada pie MUST seguir sumando el grupo al que pertenecen.

#### Scenario: Proveedor con dos regímenes
- **WHEN** un proveedor tiene retenciones en dos regímenes dentro del período
- **THEN** cada régimen cierra con "Total Regimen:" con la suma de ese régimen, y el proveedor cierra con
  "Total Proveedor:" con la suma de ambos regímenes

#### Scenario: Exportación sin cambios
- **WHEN** el usuario usa `btnExportar` con la misma configuración que imprimió
- **THEN** el Excel descargado (ver `listado-retenciones-pantalla-excel`) contiene las mismas retenciones
  que el listado impreso; el diseño del impreso no afecta a la exportación
