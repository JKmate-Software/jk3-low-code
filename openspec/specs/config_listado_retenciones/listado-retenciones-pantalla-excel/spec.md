# listado-retenciones-pantalla-excel Specification

## Purpose

Define cómo `abm/config_listado_retenciones` lista en pantalla (`btnListar`) y exporta a Excel
(`btnExportar`) las retenciones que devuelve `PROC_LIST_RETENCIONES` para un período, impuesto y
cómputo, y cómo avisa los errores y la falta de datos.

## Requirements

### Requirement: Validación de filtros antes de consultar
Antes de llamar a `wsListRetenciones`, `btnListar` y `btnExportar` SHALL validar que `fechaDesde` y
`fechaHasta` tengan valor, y que `selImpuesto` y `selComputo` tengan una opción elegida. Si falta
alguno, SHALL mostrar con `BSAlert` el mismo mensaje que hoy ("Debe seleccionar un rango de fechas
valido.", "Debe seleccionar un impuesto.", "Debe seleccionar un cómputo.") y MUST NOT llamar al
webservice.

#### Scenario: Falta el impuesto
- **WHEN** el usuario toca `btnListar` o `btnExportar` sin elegir `selImpuesto`
- **THEN** ve "Debe seleccionar un impuesto." y no se ejecuta `wsListRetenciones`

### Requirement: Listar retenciones en pantalla
`btnListar` SHALL llamar a `wsListRetenciones` con `FECHA_DESDE` y `FECHA_HASTA` en formato
`YYYY-MM-DD`, `TIPO_IMPUESTO` y `TIPO_COMPUTO` de los filtros y `EXPORTAR = 0`. Con resultados, SHALL
activar la pestaña `DATOS_EXP` (título "Retenciones") y llenar `GRILLA_DATOS_EXPORTAR` con las filas
devueltas, con la fecha mostrada `DD/MM/YYYY`.

#### Scenario: Gananciales con datos
- **WHEN** el usuario elige del 01/01/2025 al 31/01/2025, impuesto Gananciales y cómputo "A favor del
  Contribuyente", y toca `btnListar`
- **THEN** se abre la pestaña "Retenciones" y `GRILLA_DATOS_EXPORTAR` muestra la retención de OMNI S.A.
  (proveedor 1073741848, régimen "RET GCIAS HONORAR PROF", fecha 29/01/2025, comprobante
  R-0005-00000002, total pagado 1.155.000, base 1.049.901, retención 100.000)

#### Scenario: Configuración que antes fallaba en silencio
- **WHEN** el usuario elige impuesto IVA y cómputo "A favor del Contribuyente" y toca `btnListar`
- **THEN** la consulta se hace con `EXPORTAR = 0` y no devuelve "Esta configuración no genera archivo
  para exportar"; se muestran las retenciones del período o el aviso de "sin retenciones"

### Requirement: Exportar retenciones a Excel
`btnExportar` SHALL hacer la misma consulta que `btnListar` y, con resultados, SHALL descargar un
archivo `.xlsx` con una fila por retención y las columnas, en este orden: Regimen, Codigo Proveedor,
Razon Social, CUIT, Fecha, Nro. Comp Ret, Nro. Comp Pago, Total Pagado, Base Imponible, Retención.
Fecha MUST ir como fecha `DD/MM/YYYY`; Total Pagado, Base Imponible y Retención MUST ir como números;
los textos MUST ir sin espacios de relleno. El archivo MUST NOT incluir `LINEA`, `RESULTADO` ni
`MENSAJE_ERROR`. El nombre SHALL ser `retenciones_<impuesto>_<AAAAMMDD desde>_<AAAAMMDD hasta>.xlsx`.
`btnExportar` MUST NOT modificar el contenido de `GRILLA_DATOS_EXPORTAR`.

#### Scenario: Excel de Gananciales
- **WHEN** el usuario elige del 01/01/2025 al 31/01/2025, Gananciales, "A favor del Contribuyente", y
  toca `btnExportar`
- **THEN** se descarga `retenciones_<impuesto>_20250101_20250131.xlsx` con una fila de OMNI S.A., fecha
  29/01/2025, comprobante "R-0005-00000002" sin espacios al final y los importes 1155000, 1049901 y
  100000 como números

#### Scenario: Exportar sin haber listado
- **WHEN** el usuario toca `btnExportar` sin haber tocado antes `btnListar`
- **THEN** el Excel se genera igual con los filtros actuales y la grilla queda como estaba

### Requirement: Avisos de error y de resultado vacío
Si `wsListRetenciones` devuelve una fila con `RESULTADO = 0`, `btnListar` y `btnExportar` SHALL mostrar
su `MENSAJE_ERROR` con `BSAlert`, MUST NOT llenar la grilla y MUST NOT descargar un archivo. Si no
devuelve filas, SHALL mostrar con `BSAlert` "No hay retenciones para los filtros seleccionados." Si la
llamada falla, SHALL mostrar el error con `BSAlert`. Ningún camino MUST usar `alert`.

#### Scenario: Período sin retenciones
- **WHEN** el usuario elige IVA, "A favor del Contribuyente" y un período sin retenciones, y toca
  `btnExportar`
- **THEN** ve "No hay retenciones para los filtros seleccionados." y no se descarga ningún archivo

#### Scenario: Error devuelto por el SP
- **WHEN** `PROC_LIST_RETENCIONES` devuelve `RESULTADO = 0` con `MENSAJE_ERROR` "Falta ingresar el tipo
  de cómputo"
- **THEN** el usuario ve ese mensaje en un `BSAlert` y la grilla no muestra una fila vacía

### Requirement: Rótulos de pestaña y columna
La pestaña `DATOS_EXP` SHALL titularse "Retenciones" y la columna `RETENCION_GANANCIA` de
`GRILLA_DATOS_EXPORTAR` SHALL titularse "Retención".

#### Scenario: Rótulos visibles
- **WHEN** el usuario abre el formulario
- **THEN** ve las pestañas "Filtros" y "Retenciones", y la grilla muestra la columna "Retención" en lugar
  de "Retenciones Ganancia"
