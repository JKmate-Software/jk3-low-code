**Tarea JKmate:** #6897 -- Implementar formulario rep_depreciacion_bienes_xfecha para visualizar y descargar el Reporte de Depreciaciones de Activos

# Proposal

## Why

No existe un formulario web para consultar la depreciación de los bienes de uso de un período. En
el sistema de escritorio sí existe ("Reporte de Depreciación de bienes de uso por fecha"): filtra
por empresa, fechas, agrupación y estado, muestra una grilla y emite el PDF "Informe de
Depreciación de Activos Fijos".

El usuario envió capturas de los dos, que están en esta carpeta:
- `imagen (1).png`: el formulario de escritorio;
- `imagen.png`: el PDF.

Ya existen el formulario `rep_depreciacion_bienes_xfecha` (112335185) y el reporte
`RPT_depreciacion_bienes_xfecha` (1123320, sin diseño).

## What Changes

- **Botones de prueba**: se eliminan los dos que tenía el formulario ("EXCEL" y "PDF AGRUPADO") y
  se crean los controles desde cero.
- **Filtros** (como en el formulario de escritorio):
  - **Empresa**: obligatoria.
  - **Fecha desde**: obligatoria. Se ajusta siempre al día 1 del mes, igual que el SP base.
  - **Fecha hasta**: obligatoria.
  - **Agrupación**: "CUALQUIERA" por defecto. Lista solo las agrupaciones de bienes de uso.
  - **Estado**: CUALQUIERA, ACTIVO o BAJA.
- **Botón "Consultar"**: llena una grilla con los bienes del período. La grilla es de solo consulta
  y no muestra la columna de selección de fila.
- **Botón "Ver reporte"**: abre `RPT_depreciacion_bienes_xfecha` con los mismos filtros.
- **Botón "Excel"**: trae los datos de `PROC_GET_DEPREC_BIENES_XFECHA` con los mismos filtros y los
  descarga con SheetJS (`XLSX.utils.json_to_sheet` → `book_new` → `book_append_sheet` →
  `XLSX.writeFile`) como `rep_depreciacion_fechas.xlsx`, en la hoja "Depreciacion", sin las columnas
  técnicas. Si el runtime no tiene `XLSX`, avisa en vez de fallar.
- **SP nuevo `PROC_GET_DEPREC_BIENES_XFECHA`**: filtra la salida de
  `PROC_GET_AMORTIZACION_X_FECHA` por agrupación y estado, sin `SELECCION`, `COD_TALONARIO` ni
  `EXISTE`, ordenada por agrupación, subgrupo y artículo. Alimenta la grilla, el Excel y el reporte.
  El reporte 1123320 se reasigna de `PROC_GET_AMORTIZACION_X_FECHA` (112335651) a este webservice.
- **SP nuevo `PROC_GET_AGRUP_BIENES_USO`**: alimenta el combo Agrupación.
- **Diseño del reporte** según `imagen.png`:
  - parte de la plantilla estándar;
  - agrupa por Agrupación y Subgrupo;
  - tiene subtotal por subgrupo y total por agrupación en Valor compra, Dep. mensual, Dep. Acum. y
    Neto;
  - lleva 15 columnas.

Fuera de alcance:
- Cambios en `PROC_GET_AMORTIZACION_X_FECHA`.
- Cambiar la categoría del reporte.

## Capabilities

### New Capabilities
- `rep_depreciacion_bienes_xfecha/reporte-depreciacion-bienes`: consulta de la depreciación de
  bienes de uso por período, empresa, agrupación y estado, con grilla, reporte PDF y exportación a
  Excel.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/112335185-rep_depreciacion_bienes_xfecha/`, montado en el VFS de
  DESARROLLO.
- **Tools MCP**:
  - `eliminar_control` y `crear_control`;
  - `agregar_columna_grilla` / `modificar_columna_grilla`;
  - `crear_evento_formulario` / `crear_evento_control`;
  - `crear_webservice_desde_procedure`;
  - `quitar_webservice_reporte` / `agregar_webservice_reporte`;
  - `obtener_json_reporte` / `modificar_json_reporte`;
  - `linkear_reporte_formulario`;
  - `compilar_y_previsualizar`.
- **BD**: dos SP nuevos, sin cambios de tablas:
  - `db-scripts/rep_depreciacion_bienes_xfecha/pendientes/PROC_GET_DEPREC_BIENES_XFECHA.sql`;
  - `db-scripts/rep_depreciacion_bienes_xfecha/pendientes/PROC_GET_AGRUP_BIENES_USO.sql`.
- **Dependencias nuevas** en `dependencias/dependencias.json`:
  - webservices `PROC_GET_DEPREC_BIENES_XFECHA`, `PROC_GET_AGRUP_BIENES_USO` y
    `PROC_GET_EMPRESAS` (100801149);
  - reporte `RPT_depreciacion_bienes_xfecha` (1123320).
- **Objetos existentes**:
  - El reporte 1123320 cambia de webservice. Hoy no lo usa ningún formulario, porque recién se
    linkea en este change.
  - `PROC_GET_AMORTIZACION_X_FECHA` (SP y webservice 112335651) no se modifica.
