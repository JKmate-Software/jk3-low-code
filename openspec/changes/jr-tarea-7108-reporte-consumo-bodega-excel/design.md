# Design

## Context

- `PROC_LIST_STOCK_CONSUMOS` (DESARROLLO, última modificación 2026-12-03) recibe `P_ANIO`, `P_COD_DEPOSITO` y
  `P_COD_AGRUPACION`, los tres `INTEGER`. Devuelve 41 columnas: `BODEGA`, `ANIO`, `MESES_CALCULO`, `CODIGO`,
  `MATERIAL`, `AGRUPACION`, `SUBGRUPO`, `STOCK_TOTAL`, `ING_ENERO`..`ING_DICIEMBRE`, `CONS_ENERO`..`CONS_DICIEMBRE`,
  `TOTAL_INGRESOS`, `TOTAL_CONSUMOS`, `PROMEDIO_CONSUMO`, `INVENTARIO_EN_MESES` (NULL si no hubo consumo),
  `COSTO_PROMEDIO`, `COSTO_UNITARIO`, `VALOR_STOCK`, `RESULTADO`, `MENSAJE_ERROR`.
  - Ante un error (año NULL o futuro, depósito inexistente) devuelve una sola fila con `RESULTADO = 0` y
    `MENSAJE_ERROR`. Las filas válidas traen `RESULTADO = 1`.
- No existe ningún webservice sobre ese SP (`listar_webservices` con filtro `STOCK_CONSUMOS`: 0 resultados).
- Para los combos ya existen `PROC_GET_DEPOSITOS` (`COD_DEPOSITO`, `DESCRIPCION`, ...) y `PROC_GET_AGRUPACIONES`
  (`COD_AGRUPACION`, `DESCRIPCION`, ...).
- `XLSX` (SheetJS) ya está cargado en la plataforma: lo usó `config_listado_retenciones` (change archivado
  `2026-11-26-rg-ticket-75508-exportar-excel-retenciones`) sin cargarlo en su HTML.

## Goals / Non-Goals

**Goals:**
- Un formulario de una sola acción (filtros + descargar), con toda la lógica de negocio en el SP (BD-01).

**Non-Goals:**
- Grilla en pantalla, reporte imprimible o panel en `abm/exportador_excel` (ver proposal.md).
- Cambiar `PROC_LIST_STOCK_CONSUMOS`.

## Decisions

1. **Formulario no ABM** `abm/reporte_consumo_bodega`, título "Reporte de Consumo de Bodega", creado con
   `crear_formulario` vía `jkmate-form-catalogo`, en el módulo Stock y la categoría Stock (confirmados por el
   desarrollador). Sin `NOMBRE_TABLA`, por lo que no lleva DATAGRID (GRID-01).
2. **Controles** (`crear_control`, layout solo con `RESPONSIVE`), en una fila:
   - `txtAnio`: INPUT INT (24), `col-md-2`. Es un entero sin separador de miles: entra en la excepción de CTRL-03.
   - `selDeposito`: SELECT AJAX (17), `col-md-4`, `DATASET` sobre `PROC_GET_DEPOSITOS` (valor `COD_DEPOSITO`,
     texto `DESCRIPCION`), sin selección por defecto (CTRL-01).
   - `selAgrupacion`: SELECT AJAX (17), `col-md-4`, `DATASET` sobre `PROC_GET_AGRUPACIONES` (valor `COD_AGRUPACION`,
     texto `DESCRIPCION`).
   - `btnDescargarExcel`: BUTTON (25), `col-md-2`, título `<i class="fas fa-file-excel"></i> Descargar Excel`.
   - Alternativa descartada: SELECT (15) con opciones cargadas por JS. Las listas salen de la BD.
3. **Webservice** `PROC_LIST_STOCK_CONSUMOS` con `crear_webservice_desde_procedure`, que lo linkea al formulario.
   Antes de escribir el JS se verifican los nombres de parámetro registrados en `PARAMS_METODOS_WEBSERV` (pueden
   no coincidir con la firma del SP).
4. **Funciones en `SCRIPT`** (`crear_evento_formulario`), con eventos cortos:
   - `obtenerFiltrosConsumo()`: lee y valida `txtAnio` (entero >= 1900). Si no es válido muestra
     `BSAlert("Ingrese el año.")` y devuelve `null`. Si es válido, arma un objeto nuevo `{ P_ANIO }` y agrega
     `P_COD_DEPOSITO`/`P_COD_AGRUPACION` solo si tienen valor: los vacíos se omiten, no se mandan como `null`.
   - `descargarConsumoBodega()`: llama `WebserviceJKMT.Ejecutar("PROC_LIST_STOCK_CONSUMOS", filtros, ...)` y cubre
     los tres caminos de fallo: `callbackError` con `BSAlert` del detalle; fila con `RESULTADO == 0` con
     `BSAlert(MENSAJE_ERROR)`; array vacío con `BSAlert("No hay datos de consumo para los filtros seleccionados.")`.
     Si todo sale bien, llama `exportarConsumoExcel(resultados, anio)`.
   - `exportarConsumoExcel(resultados, anio)`: mapea cada fila a un objeto con encabezados en español, en el orden
     del SP y sin `RESULTADO`/`MENSAJE_ERROR`. Los textos se recortan (`trim`). Los numéricos van con `Number(...)`,
     y `INVENTARIO_EN_MESES` NULL queda como celda vacía. Después aplica `XLSX.utils.json_to_sheet`,
     `book_append_sheet(..., "Consumo bodega")` y `XLSX.writeFile(libro, "consumo_bodega_" + anio + ".xlsx")`.
     No formatea números (EVT-01): el formato lo da Excel.
5. **Eventos**: `onLoad` pone el año en curso en `txtAnio` (`moment().year()`). El `click` de `btnDescargarExcel`
   llama `descargarConsumoBodega()`. Antes de crearlos se confirma en `skills/esquema-eventos.json` que `click`
   figura para el tipo 25.

## Risks / Trade-offs

- [El SP no existe en la base de Santa Rosa] → la descarga fallaría allá. Mitigación: verificarlo antes de publicar
  y, si falta, llevarlo con la migración del archive.
- [`XLSX` no cargado en la instancia del cliente] → `XLSX is not defined`. Mitigación: verificar `typeof XLSX` en la
  vista previa. No se carga desde un CDN.
- [Volumen: todos los artículos de todas las bodegas] → la consulta puede tardar. Es un reporte anual a pedido, y el
  SP filtra a los artículos con stock o con movimientos en el año.
- [Encabezados con nombre de mes fijo] → para el año en curso, los meses futuros salen en 0. Es lo esperado: el SP
  ya lo resuelve con `MESES_CALCULO`.
