# visualizacion_datos_contratos_ss2/planes-principales-nro-documento Specification

## Purpose

Mostrar el documento (tipo + número) de cada integrante en la tabla de planes principales de `abm/visualizacion_datos_contratos_ss2`, para identificarlo sin salir del formulario.

## Requirements

### Requirement: Columna "Nro documento" en la tabla de planes principales
La tabla `#tabla_planes_principales` del HTMLBOX `PLANES_PRINCIPALES` SHALL tener una columna con encabezado "Nro documento" ubicada inmediatamente después de "Plan" y antes de "Importe", con y sin el precompilador `PRJ_COL_JDPAZ`. Cada fila que arma `generarDatosContrato()` SHALL tener su celda en esa misma posición, de modo que la cantidad y el orden de celdas coincidan con los encabezados.

#### Scenario: Cliente sin PRJ_COL_JDPAZ
- **WHEN** se abre `abm/visualizacion_datos_contratos_ss2` con un `COD_CONFIGURACION` válido y `PRJ_COL_JDPAZ` no está activo
- **THEN** los encabezados son, en orden: Nombre, Categoría, Edad, Plan, Nro documento, Importe, Fecha habilitación
- **THEN** cada fila tiene el documento del integrante en la quinta celda y el importe en la sexta

#### Scenario: Cliente con PRJ_COL_JDPAZ
- **WHEN** se abre el formulario con `PRJ_COL_JDPAZ` activo
- **THEN** los encabezados son, en orden: Nombre, Categoría, Edad, Plan, Nro documento, Valor $, Fecha de inicio, Ciudad de prestacion servicio
- **THEN** cada fila tiene el documento en la quinta celda, y las columnas "Valor $", "Fecha de inicio" y "Ciudad de prestacion servicio" siguen mostrando los mismos datos que antes del cambio

### Requirement: Formato del documento del integrante
`PROC_PLANES_CONTRATO_VENTASSTMP` SHALL devolver, en el bloque de planes principales (`PRINCIPALES = 1`), un campo `NRO_DOCUMENTO` con `PRE_CONFIG_CLIENTE.TIPO_DOCUMENTO` + un espacio + `PRE_CONFIG_CLIENTE.NRO_DOCUMENTO`, o solo el número si el tipo es vacío o nulo. La celda "Nro documento" SHALL mostrar ese valor tal cual, y SHALL quedar vacía (nunca el texto "null" ni "undefined") cuando el integrante no tiene documento.

#### Scenario: Integrante con tipo y número
- **WHEN** el integrante tiene `TIPO_DOCUMENTO = 'DNI'` y `NRO_DOCUMENTO = '30123456'` en `PRE_CONFIG_CLIENTE`
- **THEN** la celda muestra `DNI 30123456`

#### Scenario: Integrante sin tipo de documento
- **WHEN** el integrante tiene `TIPO_DOCUMENTO` vacío o nulo y `NRO_DOCUMENTO = '30123456'`
- **THEN** la celda muestra `30123456`, sin espacio inicial

#### Scenario: Integrante sin número de documento
- **WHEN** el integrante tiene `NRO_DOCUMENTO` nulo
- **THEN** la celda se muestra vacía

### Requirement: Compatibilidad del SP con sus consumidores
El campo `NRO_DOCUMENTO` SHALL agregarse al final del `RETURNS` de `PROC_PLANES_CONTRATO_VENTASSTMP`, sin cambiar los parámetros de entrada ni el nombre, tipo u orden de los campos existentes. En los bloques de adicionales (`ADICIONALES_GRP`, `ADICIONALES_IND`) SHALL devolverse `NULL`.

#### Scenario: Consumo de adicionales
- **WHEN** se ejecuta `PROC_PLANES_CONTRATO_VENTASSTMP(:COD, 0, 1, 1)`
- **THEN** todas las filas devuelven `NRO_DOCUMENTO` en `NULL` y el resto de los campos con los mismos valores que antes del cambio

#### Scenario: Reportes consumidores
- **WHEN** se genera `crm_reporte_contrato_tmp` (o cualquier otro reporte que consume el SP) para un contrato
- **THEN** el reporte se genera sin errores y con el mismo contenido que antes del cambio (incluidas las filas repetidas de adicionales individuales)

### Requirement: Tabla de adicionales individuales agrupada por integrante y plan
`#tabla_planes_individuales` SHALL mostrar una sola fila por cada integrante (`ORDEN`) y plan (`COD_PLAN_SERVICIO_SOCIAL`) con filas activas (`FECHA_BAJA IS NULL`) en `CONFIG_CLIENTE_SERV_ADIC_TEMP`. Una fila de `CONFIG_CLIENTE_SERV_ADIC_TEMP` SHALL contar si es la de menor `ORDEN_DET_CFG` de ese integrante y plan, o si tiene al menos un beneficiario en `CONFIG_CUOTA_PER_BENEF_TEMP`. El importe mostrado SHALL ser la suma de las filas que cuentan. Planes distintos de un mismo integrante SHALL seguir mostrándose en filas separadas. Esta regla la resuelve `PROC_LIST_ADIC_IND_CONTRATO_TMP` y SHALL NOT cambiar lo que devuelve `PROC_PLANES_CONTRATO_VENTASSTMP` a sus otros consumidores.

#### Scenario: Dos contrataciones del mismo plan con beneficiarios distintos
- **WHEN** el integrante con `ORDEN = 1` del contrato 642731 tiene el plan 46 en `ORDEN_DET_CFG` 1 y 2, con 38000 cada una y un beneficiario distinto en cada una
- **THEN** la tabla muestra una sola fila del plan 46 para ese integrante, con importe 76000

#### Scenario: Copias sin beneficiarios
- **WHEN** el integrante con `ORDEN = 1` del contrato 642696 tiene 4 filas activas del plan 46 (importes 38000/0/0/0) y ninguna tiene beneficiarios
- **THEN** la tabla muestra una sola fila del plan 46 para ese integrante, con importe 38000

#### Scenario: Integrante con varios planes adicionales distintos
- **WHEN** un integrante tiene activos los planes 46 (con copias) y 50, como el `ORDEN = 1` del contrato 648345
- **THEN** la tabla muestra una fila del plan 46 y una del plan 50 para ese integrante

#### Scenario: Contrato sin copias
- **WHEN** ningún integrante del contrato tiene más de una fila del mismo plan (p.ej. 639411: planes 46, 50 y 68)
- **THEN** la tabla muestra las mismas filas que antes del cambio

### Requirement: Beneficiarios de un plan adicional
Cada fila de `#tabla_planes_individuales` SHALL tener una celda "Beneficiarios". Si el integrante tiene al menos un beneficiario en ese plan, la celda SHALL mostrar un botón. Al presionarlo SHALL abrirse la modal `MODAL_BENEFICIARIOS` con la grilla `GRD_BENEFICIARIOS`, que lista todos los beneficiarios de ese integrante y plan (de todas sus filas que cuentan) con nombre, documento (tipo + número), categoría y monto asegurado. La relación es `CONFIG_CUOTA_PER_BENEF_TEMP.ORDEN_CONFCUOPERCLI = CONFIG_CLIENTE_SERV_ADIC_TEMP.ORDEN` y `CONFIG_CUOTA_PER_BENEF_TEMP.ORDEN_CONFCLISERVADIC = CONFIG_CLIENTE_SERV_ADIC_TEMP.ORDEN_DET_CFG`, dentro del mismo `COD_CONFIGURACION`. Sin beneficiarios, la celda SHALL quedar vacía.

#### Scenario: Plan con varios beneficiarios en la misma fila
- **WHEN** en el contrato 643201 se presiona el botón del plan 46 del integrante con `ORDEN = 1`
- **THEN** la modal muestra 2 beneficiarios: "prueba" y "PEPITO", con su documento, categoría y monto asegurado

#### Scenario: Beneficiarios en distintas filas del mismo plan
- **WHEN** en el contrato 642731 se presiona el botón del plan 46 del integrante con `ORDEN = 1`
- **THEN** la modal muestra "AGUERO MARICELA ELIZABETH" y "prueba"

#### Scenario: Plan sin beneficiarios
- **WHEN** el integrante no tiene beneficiarios en ese plan (p.ej. contrato 648463)
- **THEN** la celda "Beneficiarios" queda vacía, sin botón
