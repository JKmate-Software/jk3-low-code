# exportacion-comprobantes-asignados Specification

## Purpose

Exportar a Excel el listado de comprobantes asignados (formulario `abm/listado_comprobantes_asignados`) respetando todos los filtros que el usuario eligió en pantalla.

## Requirements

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
`PROC_LIST_COMPROBANTES_ASIG_JK3` SHALL conservar los mismos parámetros de entrada, en el mismo orden y con los mismos tipos, y las mismas columnas de salida, de modo que el webservice `PROC_LIST_COMPROBANTES_ASIG_JK3` funcione sin cambios.

#### Scenario: Mismas columnas de datos en el Excel
- **WHEN** se presiona `btnExportar` con una opción de listado elegida y hay datos para los filtros
- **THEN** se genera el Excel `Asignacion de comprobantes.xlsx` con las mismas columnas de datos que antes, sin `RESULTADO` ni `MENSAJE_ERROR`

### Requirement: Indicador de carga mientras se exporta
Mientras el webservice `PROC_LIST_COMPROBANTES_ASIG_JK3` procesa la exportación, el formulario SHALL mostrar el control `spinner` (Pantalla de cargando, `COD_TIPO_CONTROL` 38) sin congelar la pantalla, y `btnExportar` MUST quedar deshabilitado. Al terminar la llamada, con éxito o con error, el `spinner` SHALL ocultarse y `btnExportar` SHALL volver a habilitarse.

#### Scenario: Exportación larga
- **WHEN** el usuario elige `RADIO_COBRANZAS` sin filtros y presiona `btnExportar`
- **THEN** se ve el `spinner` mientras se procesa, `btnExportar` no responde a un segundo clic, y al llegar la respuesta el `spinner` se oculta y se descarga el Excel

#### Scenario: Error del webservice
- **WHEN** la llamada a `PROC_LIST_COMPROBANTES_ASIG_JK3` falla
- **THEN** el `spinner` se oculta, `btnExportar` se habilita de nuevo y se muestra el error con `BSAlert`

### Requirement: Aviso cuando no hay datos
Si el webservice no devuelve filas para los filtros elegidos, el formulario SHALL mostrar `BSAlert("No hay datos para los filtros seleccionados")` y MUST NOT generar el Excel ni producir un error de JavaScript.

#### Scenario: Período sin movimientos
- **WHEN** el usuario elige `RADIO_ASIGNADOS` y un período en el que no hubo asignaciones, y presiona `btnExportar`
- **THEN** se muestra "No hay datos para los filtros seleccionados" y no se descarga ningún archivo

### Requirement: Validación de filtros antes de exportar
Antes de llamar al webservice, `BTNEXPORTAR_CLICK` SHALL validar los filtros y, si alguno es inválido, MUST mostrar el mensaje con `BSAlert` y MUST NOT llamar al webservice:
- ninguna de `RADIO_PENDIENTES`, `RADIO_ASIGNADOS`, `RADIO_DES_ASIG`, `RADIO_VENTAS` o `RADIO_COBRANZAS` elegida → "Seleccione el tipo de listado";
- `fecha_desde` o `fecha_hasta` cargada con una fecha que no es válida en formato DD/MM/YYYY → "La fecha Desde no es válida" / "La fecha Hasta no es válida";
- `fecha_desde` posterior a `fecha_hasta` → "La fecha Desde no puede ser posterior a la fecha Hasta".

#### Scenario: Sin tipo de listado
- **WHEN** el usuario presiona `btnExportar` sin elegir ninguna opción de listado
- **THEN** se muestra "Seleccione el tipo de listado" y no se llama a `PROC_LIST_COMPROBANTES_ASIG_JK3`

#### Scenario: Fecha inválida
- **WHEN** el usuario escribe a mano 32/10/2026 en `fecha_desde` y presiona `btnExportar`
- **THEN** se muestra "La fecha Desde no es válida" y no se llama al webservice

#### Scenario: Fechas invertidas
- **WHEN** el usuario carga `fecha_desde` 31/10/2026 y `fecha_hasta` 01/10/2026 y presiona `btnExportar`
- **THEN** se muestra "La fecha Desde no puede ser posterior a la fecha Hasta" y no se llama al webservice

#### Scenario: Fechas vacías
- **WHEN** el usuario deja vacías `fecha_desde` y `fecha_hasta` y elige una opción de listado
- **THEN** la validación de fechas no frena la exportación
