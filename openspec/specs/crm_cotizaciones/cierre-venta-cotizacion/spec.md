# cierre-venta-cotizacion Specification

## Purpose

Define, para cada fila del listado de `abm/crm_cotizaciones`, qué tarjeta se pinta y qué hace su botón
según el tipo de cotización, con qué vendedor se crea el precontrato al cerrar una venta y cómo se
muestran los datos que faltan.

## Requirements

### Requirement: Tarjeta y cierre según el tipo de cotización
El formulario SHALL pintar con la tarjeta de servicios sociales, cuyo botón llama a `cerrarVentaSS()`,
solo las filas de `PROC_GET_COTIZACIONES_VEND_CRM` con `TIPO_COTIZACION` igual a 'ss'. Toda otra fila
('producto' o 'pre contrato') MUST pintarse con la tarjeta de pre contrato, cuyo botón llama a
`cerrarVenta()` con `COD_COTIZACION_MOV` y `COD_CONTRATO` de la fila.

#### Scenario: Cotización de producto sin precontrato
- **WHEN** `PROC_GET_COTIZACIONES_VEND_CRM` devuelve una fila con `TIPO_COTIZACION` 'producto',
  `COD_COTIZACION_MOV` 80 y `COD_CONTRATO` nulo
- **THEN** se pinta la tarjeta de pre contrato con el botón "Cerrar venta"
- **AND** al pulsarlo, `ws_crm_crear_precontrato_2` crea el precontrato,
  `PROC_SET_CODPRECONT_COTIZ` lo vincula a la cotización 80 y el navegador abre
  `abm/crm_carga_titular` con `cod_prospecto` y `cod_pre_contrato` del precontrato nuevo

#### Scenario: Cotización con precontrato
- **WHEN** la fila tiene `TIPO_COTIZACION` 'pre contrato' y `COD_CONTRATO` informado
- **THEN** se pinta la tarjeta de pre contrato con el botón "Continuar venta", que abre
  `abm/crm_carga_titular` con ese precontrato sin crear otro

#### Scenario: Cotización de servicios sociales
- **WHEN** la fila tiene `TIPO_COTIZACION` 'ss'
- **THEN** se pinta la tarjeta de servicios sociales y su botón abre
  `abm/crm_cotizacion_adicionales` con `cod_configuracion` igual a `COD_CONTRATO` de la fila

### Requirement: El precontrato se crea con el vendedor de la cotización
`PROC_GET_COTIZACIONES_VEND_CRM` SHALL devolver en `COD_VENDEDOR_COTIZACION` el vendedor dueño de cada
fila: el vendedor seleccionado en `selVendedores` para sus propias cotizaciones, o el vendedor de su
equipo para las del equipo. Al crear un precontrato desde una cotización, `cerrarVenta()` MUST enviar
ese valor como `COD_VENDEDOR` a `ws_crm_crear_precontrato_2`. Si la fila no trae
`COD_VENDEDOR_COTIZACION`, MUST enviar `COD_VENDEDOR_POR_DEFECTO` del usuario logueado.

#### Scenario: Jefe cierra la venta de un vendedor de su equipo
- **WHEN** un jefe de equipo pulsa "Cerrar venta" en una cotización 'producto' de un vendedor de su
  equipo
- **THEN** el precontrato se crea con `COD_VENDEDOR` igual al vendedor dueño de la cotización, no al
  del jefe

#### Scenario: Vendedor cierra su propia cotización
- **WHEN** un vendedor sin equipo pulsa "Cerrar venta" en su cotización 'producto'
- **THEN** el precontrato se crea con su propio `COD_VENDEDOR`

#### Scenario: Base sin la columna nueva
- **WHEN** `PROC_GET_COTIZACIONES_VEND_CRM` no devuelve `COD_VENDEDOR_COTIZACION`
- **THEN** el precontrato se crea con `COD_VENDEDOR_POR_DEFECTO` del usuario logueado

### Requirement: Datos faltantes se muestran vacíos
Las tarjetas SHALL mostrar vacío, nunca los textos "null" ni "undefined", cuando la fila no trae
`COD_COTIZACION_MOV`, `COD_CONTRATO`, `PROSPECTO` o `TELEFONO`. Los valores que recibe el botón de la
tarjeta MUST seguir siendo los de la fila, incluido el nulo.

#### Scenario: Cotización sin precontrato
- **WHEN** se pinta una fila 'producto' con `COD_CONTRATO` nulo
- **THEN** la línea "N° Pre contrato:" queda sin valor y el botón sigue llamando a
  `cerrarVenta(<COD_COTIZACION_MOV>, null)`

#### Scenario: Precontrato sin cotización ni cliente
- **WHEN** se pinta una fila 'pre contrato' con `COD_COTIZACION_MOV` y `PROSPECTO` nulos
- **THEN** "N° Cotización:" y el nombre del cliente quedan sin valor y el botón sigue llamando a
  `cerrarVenta(null, <COD_CONTRATO>)`

#### Scenario: Base sin teléfono
- **WHEN** `PROC_GET_COTIZACIONES_VEND_CRM` no devuelve `TELEFONO`
- **THEN** el teléfono de la tarjeta queda vacío
