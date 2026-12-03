## Purpose

Exportar a Excel el listado de comprobantes asignados (formulario `abm/listado_comprobantes_asignados`) respetando todos los filtros que el usuario eligió en pantalla.

## ADDED Requirements

### Requirement: El período filtra la exportación
Cuando el usuario indica `fecha_desde` y/o `fecha_hasta`, el Excel que genera `btnExportar` (`BTNEXPORTAR_CLICK`, webservice `PROC_LIST_COMPROBANTES_ASIG_JK3`) SHALL incluir solo filas cuya fecha de referencia esté dentro del período, con ambos extremos incluidos. La fecha de referencia depende del tipo de listado: `FECHA_ASIGNACION` en Asignados, `FECHA_SALIDA` en Desasignados, la fecha de la constancia de asignación en Ventas y la fecha del movimiento de fondos en Cobranzas. Esto MUST cumplirse aunque no se haya marcado `CHECK_COMPROBANTE` (`P_NRO_COMPROBANTE` nulo).

#### Scenario: Asignados de octubre sin comprobante puntual
- **WHEN** el usuario elige `RADIO_ASIGNADOS`, `fecha_desde` 01/10/2026 y `fecha_hasta` 31/10/2026, sin marcar `CHECK_COMPROBANTE`, y presiona `btnExportar`
- **THEN** todas las filas del Excel tienen `FECHA_ASIGNACION` entre el 01/10/2026 y el 31/10/2026, y no aparece ninguna asignación de otro mes

#### Scenario: Período con talonario
- **WHEN** el usuario elige un `select_talonario`, `RADIO_ASIGNADOS` y el período de octubre 2026, y presiona `btnExportar`
- **THEN** el Excel trae solo asignaciones de ese talonario dentro de octubre 2026

#### Scenario: Último día del período
- **WHEN** existe una asignación con `FECHA_ASIGNACION` el 31/10/2026 y el período elegido termina el 31/10/2026
- **THEN** esa asignación aparece en el Excel

#### Scenario: Sin período
- **WHEN** el usuario deja vacíos `fecha_desde` y `fecha_hasta`
- **THEN** la exportación no filtra por fecha (comportamiento actual)

#### Scenario: Cada tipo de listado respeta el período
- **WHEN** el usuario elige `RADIO_DES_ASIG`, `RADIO_VENTAS` o `RADIO_COBRANZAS` con el período de octubre 2026
- **THEN** cada fila del Excel tiene su fecha de referencia (`FECHA_SALIDA`, fecha de la constancia o fecha del movimiento de fondos, según corresponda) dentro de octubre 2026

### Requirement: El rango de números filtra la exportación
Con `CHECK_TALONARIO` marcado, un talonario elegido y `comp_desde`/`comp_hasta` cargados, la exportación SHALL incluir solo comprobantes cuyo número esté dentro del rango, también cuando `P_NRO_COMPROBANTE` es nulo.

#### Scenario: Rango de números sin comprobante puntual
- **WHEN** el usuario elige un talonario, marca `CHECK_TALONARIO`, carga `comp_desde` 100 y `comp_hasta` 200, y exporta
- **THEN** todas las filas corresponden a comprobantes de ese talonario con número entre 100 y 200

### Requirement: El comprobante puntual sigue funcionando
Con `CHECK_COMPROBANTE` marcado y un número en `nro_comprobante`, la exportación SHALL traer solo las filas de ese comprobante y SHALL seguir aplicando el período, el asignador y el receptor elegidos.

#### Scenario: Comprobante puntual con período
- **WHEN** el usuario marca `CHECK_COMPROBANTE`, carga un número de comprobante asignado en octubre 2026 y elige el período de octubre 2026
- **THEN** el Excel trae solo ese comprobante

#### Scenario: Comprobante puntual fuera del período
- **WHEN** el usuario carga un comprobante asignado en marzo 2026 y elige el período de octubre 2026
- **THEN** el Excel no trae filas de ese comprobante

### Requirement: La firma del listado no cambia
`PROC_LIST_COMPROBANTES_ASIG_JK3` SHALL conservar los mismos parámetros de entrada, en el mismo orden y con los mismos tipos, y las mismas columnas de salida, de modo que `BTNEXPORTAR_CLICK` y el webservice `PROC_LIST_COMPROBANTES_ASIG_JK3` funcionen sin cambios.

#### Scenario: Exportación sin cambios en el formulario
- **WHEN** se aplica la corrección y se presiona `btnExportar` sin modificar el JS del formulario
- **THEN** se genera el Excel `Asignacion de comprobantes.xlsx` con las mismas columnas que antes
