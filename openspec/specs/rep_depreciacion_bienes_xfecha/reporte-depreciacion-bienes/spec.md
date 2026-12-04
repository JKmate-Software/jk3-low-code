# rep_depreciacion_bienes_xfecha/reporte-depreciacion-bienes Specification

## Purpose

Permite consultar la depreciación de los bienes de uso por período, empresa, agrupación y estado,
desde el formulario `rep_depreciacion_bienes_xfecha` (112335185). El resultado se ve en una grilla,
en el reporte `RPT_depreciacion_bienes_xfecha` o en un Excel.

## Requirements

### Requirement: Filtros del formulario
El formulario SHALL tener estos filtros:

| Control | Tipo | Valor por defecto |
|---|---|---|
| `ddlEmpresa` | SELECT AJAX sobre `PROC_GET_EMPRESAS` | - |
| `txtFechaDesde` | fecha | día 1 del mes actual |
| `txtFechaHasta` | fecha | fecha actual |
| `ddlAgrupacion` | SELECT AJAX sobre `PROC_GET_AGRUP_BIENES_USO` | "CUALQUIERA" (0) |
| `ddlEstado` | lista fija: CUALQUIERA, ACTIVO, BAJA | "CUALQUIERA" |

#### Scenario: Valores por defecto al abrir
- **WHEN** el usuario abre `rep_depreciacion_bienes_xfecha` el 2026-11-23
- **THEN** `txtFechaDesde` muestra 01/11/2026, `txtFechaHasta` muestra 23/11/2026, `ddlAgrupacion`
  muestra "CUALQUIERA" y `ddlEstado` muestra "CUALQUIERA"

#### Scenario: Agrupaciones disponibles
- **WHEN** el usuario despliega `ddlAgrupacion`
- **THEN** ve "CUALQUIERA" y solo las agrupaciones que tienen subgrupos con prefijo `BU` o `SEBU`

### Requirement: Fecha desde ajustada al día 1 del mes
Cada vez que cambia `txtFechaDesde`, el formulario SHALL ajustar su valor al día 1 del mes elegido,
porque `PROC_GET_AMORTIZACION_X_FECHA` procesa el período desde ese día.

#### Scenario: Usuario elige un día intermedio
- **WHEN** el usuario carga 15/03/2026 en `txtFechaDesde`
- **THEN** `txtFechaDesde` queda en 01/03/2026

### Requirement: Validación de filtros
Antes de llamar al servidor (desde `btnConsultar`, `btnVerReporte` o `btnExcel`), el formulario
SHALL validar que `ddlEmpresa`, `txtFechaDesde` y `txtFechaHasta` tengan valor y que
`txtFechaDesde` <= `txtFechaHasta`. Si falla, MUST mostrar un mensaje y MUST NOT llamar al servidor.

#### Scenario: Empresa sin elegir
- **WHEN** el usuario presiona `btnConsultar` sin elegir una opción en `ddlEmpresa`
- **THEN** se muestra un mensaje pidiendo la empresa y la grilla no cambia

#### Scenario: Rango invertido
- **WHEN** `txtFechaDesde` es 01/06/2026, `txtFechaHasta` es 31/05/2026 y el usuario presiona
  `btnVerReporte`
- **THEN** se muestra un mensaje indicando que la fecha desde no puede ser mayor que la fecha hasta

### Requirement: Datos filtrados por agrupación y estado
`PROC_GET_DEPREC_BIENES_XFECHA` SHALL devolver las filas de `PROC_GET_AMORTIZACION_X_FECHA` para
`FECHA_DESDE`, `FECHA_HASTA` y `PCOD_EMPRESA`, con estos filtros:
- `PCOD_AGRUPACION` 0 o nulo trae todas; si no, solo esa agrupación.
- `PESTADO` vacío o nulo trae todos; si no, solo `ESTADO` igual a ese valor.

Las filas van ordenadas por `AGRUPACION`, `SUBGRUPO` y `COD_ARTICULO`, y MUST NOT incluir las
columnas `SELECCION`, `COD_TALONARIO` ni `EXISTE`.

#### Scenario: Filtro por agrupación y estado
- **WHEN** se ejecuta con la agrupación 93 ("EQUIPO DE COMPUTACION") y `PESTADO` 'ACTIVO'
- **THEN** todas las filas tienen `AGRUPACION` "EQUIPO DE COMPUTACION" y `ESTADO` "ACTIVO"

#### Scenario: Sin filtros adicionales
- **WHEN** se ejecuta con `PCOD_AGRUPACION` 0 y `PESTADO` ''
- **THEN** devuelve las mismas filas que `PROC_GET_AMORTIZACION_X_FECHA` con esas fechas y empresa

### Requirement: Consultar en grilla
Al presionar `btnConsultar` con los filtros válidos, el formulario SHALL llenar la grilla
`grdBienes` con el resultado de `PROC_GET_DEPREC_BIENES_XFECHA` para los cinco filtros. Si no hay
filas, MUST vaciar la grilla y avisar que no hay datos. `grdBienes` es de solo consulta y MUST NOT
mostrar la columna de selección de fila.

#### Scenario: Consulta con resultados
- **WHEN** los filtros son válidos y el usuario presiona `btnConsultar`
- **THEN** `grdBienes` muestra una fila por bien, con código, descripción, agrupación, subgrupo,
  estado, fechas, vida útil, valor de compra, depreciación mensual, depreciación acumulada, neto,
  comprobante, proveedor, ubicación y custodio

#### Scenario: Consulta sin resultados
- **WHEN** no hay bienes para los filtros y el usuario presiona `btnConsultar`
- **THEN** `grdBienes` queda vacía y se muestra un aviso de que no hay datos

#### Scenario: Grilla sin selección
- **WHEN** se carga el formulario y el usuario presiona `btnConsultar` con resultados
- **THEN** `grdBienes` no muestra la columna de selección (ni celda `select-checkbox` ni
  `input[type="checkbox"][name="_CLAVE_PRIMARIA"]`)

### Requirement: Ver reporte
Al presionar `btnVerReporte` con los filtros válidos, el formulario SHALL abrir
`RPT_depreciacion_bienes_xfecha` con los cinco filtros como parámetros. El reporte se alimenta de
`PROC_GET_DEPREC_BIENES_XFECHA`.

#### Scenario: Abrir el reporte
- **WHEN** los filtros son válidos y el usuario presiona `btnVerReporte`
- **THEN** se abre el visor de `RPT_depreciacion_bienes_xfecha` con el título "Informe de
  Depreciación de Activos Fijos" y el rango "Desde ... hasta ..." de los filtros

### Requirement: Diseño agrupado del reporte
`RPT_depreciacion_bienes_xfecha` SHALL agrupar por `AGRUPACION` y, dentro de cada una, por
`SUBGRUPO`. Mostrará las columnas Cod., Cod. barra, Descripción, Estado, Baja, Alta, Vida útil,
Valor compra, Dep. mensual, Dep. Acum., Neto, Comprobante, Proveedor, Ubicación y Custodio. Cada
grupo MUST cerrar con un "Total por" que sume Valor compra, Dep. mensual, Dep. Acum. y Neto.

#### Scenario: Reporte con dos subgrupos en una agrupación
- **WHEN** la agrupación "EQUIPO DE COMPUTACION" tiene los subgrupos "SE ESCANER" (Valor compra
  1149,00) y "SE LAPTOP" (Valor compra 672,00), y el usuario presiona `btnVerReporte`
- **THEN** el reporte muestra "Total por SE ESCANER" con 1149,00, "Total por SE LAPTOP" con 672,00
  y "Total por EQUIPO DE COMPUTACION" con 1821,00

### Requirement: Exportar a Excel
Al presionar `btnExcel` con los filtros válidos, el formulario SHALL obtener el resultado de
`PROC_GET_DEPREC_BIENES_XFECHA` para los cinco filtros y descargarlo con SheetJS (`XLSX`) en el
archivo `rep_depreciacion_fechas.xlsx`, hoja "Depreciacion". Si `XLSX` no existe, MUST mostrar un
aviso de exportación no disponible sin generar un error de JS. Si la consulta falla, MUST mostrar
el error recibido. Si no hay filas, MUST avisar y no descargar.

#### Scenario: Exportación con filtros válidos
- **WHEN** los filtros son válidos y el usuario presiona `btnExcel`
- **THEN** se descarga `rep_depreciacion_fechas.xlsx` con `COD_ARTICULO` y sin `SELECCION`,
  `COD_TALONARIO` ni `EXISTE`

#### Scenario: Sin resultados
- **WHEN** los filtros son válidos, el SP no devuelve filas y el usuario presiona `btnExcel`
- **THEN** se muestra un aviso de que no hay datos y no se descarga ningún archivo

#### Scenario: Runtime sin XLSX
- **WHEN** `typeof XLSX` es `"undefined"` y el usuario presiona `btnExcel`
- **THEN** se muestra el aviso de exportación no disponible y no aparece el error "XLSX is not
  defined"
