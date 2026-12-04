# Spec Delta

## Purpose

Permite bajar a Excel, desde el formulario `abm/reporte_consumo_bodega`, el consumo anual de bodega por artículo
que calcula `PROC_LIST_STOCK_CONSUMOS`, filtrado por año, depósito y agrupación.

## ADDED Requirements

### Requirement: Filtros del reporte
El formulario `abm/reporte_consumo_bodega` SHALL ofrecer los filtros `txtAnio` (año, obligatorio), `selDeposito`
(depósito, opcional, lista desde `PROC_GET_DEPOSITOS`) y `selAgrupacion` (agrupación, opcional, lista desde
`PROC_GET_AGRUPACIONES`). Al abrir, `txtAnio` SHALL tener el año en curso y los otros dos SHALL quedar vacíos.

#### Scenario: Valores al abrir
- **WHEN** el usuario abre el formulario el 2026-12-03
- **THEN** `txtAnio` muestra 2026, y `selDeposito` y `selAgrupacion` están vacíos

#### Scenario: Listas de depósitos y agrupaciones
- **WHEN** el usuario despliega `selDeposito` o `selAgrupacion`
- **THEN** ve las descripciones que devuelven `PROC_GET_DEPOSITOS` y `PROC_GET_AGRUPACIONES`, respectivamente

### Requirement: Año obligatorio
Al presionar `btnDescargarExcel` sin un año válido (vacío, no entero o menor a 1900), el formulario SHALL mostrar
un aviso y SHALL NOT llamar al webservice `PROC_LIST_STOCK_CONSUMOS`.

#### Scenario: Año vacío
- **WHEN** el usuario borra `txtAnio` y presiona `btnDescargarExcel`
- **THEN** se muestra "Ingrese el año." y no se llama al webservice ni se descarga nada

### Requirement: Descarga del Excel
Al presionar `btnDescargarExcel` con un año válido, el formulario SHALL llamar al webservice
`PROC_LIST_STOCK_CONSUMOS` con `P_ANIO`, `P_COD_DEPOSITO` y `P_COD_AGRUPACION`, omitiendo los opcionales vacíos, y
SHALL descargar un `.xlsx` con una fila por artículo devuelto.

#### Scenario: Solo año
- **WHEN** el usuario deja `selDeposito` y `selAgrupacion` vacíos, con `txtAnio` = 2025, y presiona
  `btnDescargarExcel`
- **THEN** se descarga `consumo_bodega_2025.xlsx` con todos los artículos de todas las bodegas y agrupaciones, y la
  columna Bodega dice "TODAS LAS BODEGAS"

#### Scenario: Con depósito y agrupación
- **WHEN** el usuario elige un depósito y una agrupación y presiona `btnDescargarExcel`
- **THEN** el Excel trae solo los artículos de esa agrupación, con los movimientos de ese depósito, y la columna
  Bodega dice la descripción del depósito

### Requirement: Contenido del Excel
El Excel SHALL tener una hoja "Consumo bodega" con las 39 columnas de datos de `PROC_LIST_STOCK_CONSUMOS` en el orden
del SP, sin `RESULTADO` ni `MENSAJE_ERROR`, con encabezados legibles en español. Las cantidades, promedios, costos e
importes SHALL quedar como números de Excel, no como texto.

#### Scenario: Encabezados y números
- **WHEN** el usuario abre el `.xlsx` descargado
- **THEN** ve encabezados como "Código", "Material", "Stock total", "Ingreso enero", "Consumo enero", "Valor stock",
  y puede sumar en Excel las columnas numéricas

### Requirement: Errores y resultado vacío
Si el SP devuelve una fila con `RESULTADO` = 0, el formulario SHALL mostrar su `MENSAJE_ERROR` con `BSAlert`. Si
la llamada falla, SHALL mostrar el error. Si no hay filas, SHALL avisar que no hay datos. En los tres casos
SHALL NOT descargar ningún archivo.

#### Scenario: Año futuro
- **WHEN** el usuario ingresa 2030 en `txtAnio` y presiona `btnDescargarExcel`
- **THEN** se muestra "El anio 2030 todavia no empieza." (`MENSAJE_ERROR` del SP) y no se descarga nada

#### Scenario: Sin datos
- **WHEN** los filtros no devuelven ningún artículo
- **THEN** se muestra "No hay datos de consumo para los filtros seleccionados." y no se descarga nada

#### Scenario: Falla de la llamada
- **WHEN** la llamada al webservice `PROC_LIST_STOCK_CONSUMOS` falla
- **THEN** se muestra un `BSAlert` con el detalle del error y no se descarga nada
