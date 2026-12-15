# Design

## Context

- **Formulario** `rep_depreciacion_bienes_xfecha` (112335185):
  - Montado en el VFS de DESARROLLO y asignado al desarrollador.
  - Proceso `abm/...` sin `NOMBRE_TABLA`, por lo que solo admite eventos de formulario no-ABM
    (`onLoad` y `SCRIPTS`).
  - Tiene dos botones de prueba (`CONTROL_FORM_112333178` "EXCEL" y `CONTROL_FORM_112333179`
    "PDF AGRUPADO"), que se eliminan.
- **Referencias del usuario** en esta carpeta:
  - `imagen (1).png`: formulario de escritorio. Filtros Empresa, Fecha desde, Fecha hasta,
    Agrupación y Estado, botón Consultar y grilla con las columnas de `PROC_GET_AMORTIZACION_X_FECHA`.
  - `imagen.png`: PDF agrupado por Agrupación y Subgrupo, con totales.
- **`PROC_GET_AMORTIZACION_X_FECHA`** (SP y webservice 112335651):
  - Recibe fechas y empresa.
  - Lleva `FECHA_DESDE` al día 1 con `FIRSTDAY`.
  - Con empresa nula trae solo los bienes sin empresa.
  - Devuelve `AGRUPACION` y `SUBGRUPO` como descripción, no como código.
  - Probablemente lo usa el sistema de escritorio, así que no se toca.
- **`AGRUPACIONES.DESCRIPCION`**: VARCHAR(50), única en DESARROLLO (verificado el 2026-11-23). Hay 22
  agrupaciones con subgrupos `BU`/`SEBU`.
- **Firmas de la API**, según `skills/api/` del formulario:
  - `ReporteJKMT.stimulsoft(reporte, parametros, titulo, modal, pdf)`;
  - `WebserviceJKMT.Ejecutar(nombre, params, ok, error)`;
  - `FuncionesGrillas.llenarGrilla(id, data)`.
- **`WebapiJKMT.exportar`**: no está en `api/cWebapiJKMT.js` del formulario. Por eso el Excel se
  genera del lado del cliente con SheetJS (`XLSX`), a pedido del desarrollador (tarea #6897).

## Goals / Non-Goals

**Goals:**
- Paridad funcional con el formulario de escritorio (filtros y grilla), más el PDF de la imagen y
  el Excel.

**Non-Goals:**
- Modificar `PROC_GET_AMORTIZACION_X_FECHA`.
- Corregir su `first 1` sin `ORDER BY` en `FECHA_DEPRECIACION` y `NRO_COMPROBANTE`.

## Decisions

### D1 - Un solo SP de datos para la grilla, el Excel y el reporte

`PROC_GET_DEPREC_BIENES_XFECHA(FECHA_DESDE, FECHA_HASTA, PCOD_EMPRESA, PCOD_AGRUPACION, PESTADO)`
es un SP nuevo que lee `PROC_GET_AMORTIZACION_X_FECHA`. Tres decisiones:
- **Filtro de agrupación**: resuelve la descripción con `AGRUPACIONES` y compara con `P.AGRUPACION`,
  porque el SP base no devuelve el código. Es seguro mientras la descripción sea única.
- **Orden**: `AGRUPACION, SUBGRUPO, COD_ARTICULO`, que es el orden que necesitan los grupos del
  reporte.
- **Columnas**: las nombra una por una y deja afuera `SELECCION`, `COD_TALONARIO` y `EXISTE`.

Alternativas descartadas:
- Agregar parámetros a `PROC_GET_AMORTIZACION_X_FECHA`: es compartido.
- Filtrar en JS: viola BD-01 y no aplicaría al PDF ni al Excel.
- Un webservice DATASET_SQL con un `select`: la regla de la empresa es "solo invocación a
  procedures".

Los nombres de los SP respetan el límite de 31 caracteres. El anterior `..._X_FECHA_XLS` tenía 33.

### D2 - Controles

Se eliminan primero `CONTROL_FORM_112333178` y `CONTROL_FORM_112333179`. Después se crean:

| ID | Tipo | Título | RESPONSIVE | Extra |
|---|---|---|---|---|
| `ddlEmpresa` | SELECT AJAX (17) | "Empresa" | `col-md-4` | `DATASET` `SELECT COD_EMPRESA, RAZON_SOCIAL FROM PROC_GET_EMPRESAS`, clave `COD_EMPRESA`, desc. `RAZON_SOCIAL` |
| `txtFechaDesde` | INPUT DATE2 (27) | "Fecha desde (día 1 del mes)" | `col-md-4` | |
| `txtFechaHasta` | INPUT DATE2 (27) | "Fecha hasta" | `col-md-4` | |
| `ddlAgrupacion` | SELECT AJAX (17) | "Agrupación" | `col-md-4` | `DATASET` `SELECT COD_AGRUPACION, DESCRIPCION FROM PROC_GET_AGRUP_BIENES_USO`, `POR_DEFECTO` 0, `POR_DEFECTO_DESC` "CUALQUIERA" |
| `ddlEstado` | SELECT (15) | "Estado" | `col-md-4` | Opciones cargadas en `onLoad` |
| `btnConsultar` | BUTTON (25) | "Consultar" | `col-md-2` | |
| `btnVerReporte` | BUTTON (25) | "Ver reporte" | `col-md-2` | |
| `btnExcel` | BUTTON (25) | "Excel" | `col-md-2` | |
| `grdBienes` | SELGRID (20) | "Bienes" | `col-md-12` | |

- **Fechas**: tipo 27, porque el 18 no admite eventos según `relaciones_controles`.
- **`ddlEstado`**: entra en la excepción de CTRL-01 (lista fija y corta: CUALQUIERA `''`, ACTIVO,
  BAJA). Los valores coinciden con el `IIF` del SP base.
- **`ddlAgrupacion`**: la fila "CUALQUIERA" la arma el SP (BD-01).

### D3 - Columnas de `grdBienes`

Son 17: las 15 del PDF más Agrupación y Subgrupo, para leer la grilla sin los encabezados de grupo.
El resto de las columnas está en el Excel.

| Columna | `CAMPO` |
|---|---|
| Agrupación | `AGRUPACION` |
| Subgrupo | `SUBGRUPO` |
| Cod. | `COD_ARTICULO` (`CLAVE_PRIMARIA`) |
| Cod. barra | `CODIGO_BARRA` |
| Descripción | `ARTICULO` |
| Estado | `ESTADO` |
| Baja | `FECHA_BAJA` |
| Alta | `FECHA_ALTA` |
| Vida útil | `VIDA_UTIL` |
| Valor compra | `PRECIO_COMPRA` |
| Dep. mensual | `DEPRECIACION` |
| Dep. Acum. | `MONTO_DEPRECIADO_TOTAL` |
| Neto | `SALDO_DEPRECIACION` |
| Comprobante | `NRO_COMPROBANTE_COMPRA` |
| Proveedor | `PROVEEDOR` |
| Ubicación | `UBICACION` |
| Custodio | `EMPLEADO_CUSTODIO` |

- **Clase numérica (GRID-02)**: las columnas numéricas (Valor compra, Dep. mensual, Dep. Acum.,
  Neto) llevan `jk_Numero`.
- **Vida útil**: es un entero sin formato (CTRL-03).
- **Comprobante**: en el PDF es el de compra, porque coincide con la factura del proveedor.
- **Sin selección**: ningún evento lee la fila seleccionada, así que la columna de selección se
  oculta con `FuncionesGrillas.ocultarSeleccion('grdBienes')` en `onLoad`, antes de cualquier
  llenado (mismo patrón que `dm-vercertificados-pestana-y-ocultar-seleccion`).

### D4 - Fecha desde

- `change` de `txtFechaDesde` la ajusta al día 1.
- `onLoad` carga los valores por defecto y las opciones de `ddlEstado`, y oculta la selección de
  `grdBienes` (D3).
- Es solo presentación; la regla real la aplica el SP base.

### D5 - Eventos

Todo en `SCRIPTS`:
- `validarFiltros()`: devuelve `true` o `false` y muestra el mensaje con `BSAlert`.
- `armarParams()`: devuelve `{ FECHA_DESDE, FECHA_HASTA, PCOD_EMPRESA, PCOD_AGRUPACION, PESTADO }`.
  `PCOD_AGRUPACION` es 0 si está vacío y `PESTADO` es `''` si es CUALQUIERA.
- `primerDiaMes()`.
- `consultar()`: `WebserviceJKMT.Ejecutar('PROC_GET_DEPREC_BIENES_XFECHA', params, ok, error)` y
  `FuncionesGrillas.llenarGrilla('grdBienes', filas)`. Sin filas, vacía la grilla y avisa.
- `verReporte()`: `ReporteJKMT.stimulsoft('RPT_depreciacion_bienes_xfecha', params,
  'Informe de Depreciación de Activos Fijos', true)`.
- `exportarExcel()`: valida los filtros y controla `typeof XLSX`. Si no está cargado, avisa con
  `BSAlert`. Si está, llama a `WebserviceJKMT.Ejecutar('PROC_GET_DEPREC_BIENES_XFECHA',
  armarParams(), ok, callbackError)`. En `ok`, `resultados` son las filas devueltas: si no hay,
  avisa y no descarga; si hay:
  ```js
  let filename = 'rep_depreciacion_fechas.xlsx';
  let ws = XLSX.utils.json_to_sheet(resultados, { origin: "A1" });
  let wb = XLSX.utils.book_new();
  XLSX.utils.book_append_sheet(wb, ws, "Depreciacion");
  XLSX.writeFile(wb, filename);
  ```
  El SP ya excluye `SELECCION`, `COD_TALONARIO` y `EXISTE`, así que no hace falta filtrar columnas.

Eventos por ámbito:

| Ámbito | Evento | Qué hace |
|---|---|---|
| Formulario | `SCRIPTS` | Define las funciones de arriba |
| Formulario | `onLoad` | Valores por defecto, opciones de `ddlEstado` y `ocultarSeleccion('grdBienes')` |
| `txtFechaDesde` | `change` | Ajusta al día 1 |
| `btnConsultar` | `click` | Llama a `consultar` |
| `btnVerReporte` | `click` | Llama a `verReporte` |
| `btnExcel` | `click` | Llama a `exportarExcel` |

### D6 - Webservices y reporte

- **Webservices**: `crear_webservice_desde_procedure(112335185, ...)` para
  `PROC_GET_DEPREC_BIENES_XFECHA` y `PROC_GET_AGRUP_BIENES_USO`. Los crea con el nombre del SP y los
  linkea.
- **`PROC_GET_EMPRESAS`** (100801149): ya existe y se linkea con `linkear_webservice_formulario`.
- **Reporte 1123320**:
  - `quitar_webservice_reporte` de 112335651 y `agregar_webservice_reporte` de
    `PROC_GET_DEPREC_BIENES_XFECHA`;
  - `linkear_reporte_formulario`.

### D7 - Diseño del reporte

Sigue `skills/editar_json_reporte.md`:
1. Se carga tal cual `plantilla-estandar-reporte-stimulsoft.json` en 1123320. Su `ReportTitle` ya
   trae el logo, la razón social, el domicilio y el teléfono desde `INFO_EMPRESA`, que cubren
   "Locación/Dirección/Teléfono" de la imagen.
2. Se reemplaza el nombre del reporte por "Informe de Depreciación de Activos Fijos" y se agrega
   "Desde {FECHA_DESDE} hasta {FECHA_HASTA}". Los parámetros de `ReporteJKMT.stimulsoft` no llegan
   al reporte como variables, así que las fechas salen de las columnas `RANGO_DESDE` y `RANGO_HASTA`
   del SP (eco de los parámetros; Firebird no deja repetir el nombre de un parámetro de entrada en
   una salida). Decisión del 2026-11-24, task 2.3.
3. Se agrega el dataset `PROC_GET_DEPREC_BIENES_XFECHA` en `Dictionary.DataSources`, con todas las
   columnas `System.String`.
4. Para sumar los totales se convierten los valores a número dentro de la expresión.
5. Bandas:
   - `StiHeaderBand`: los 15 títulos de columna.
   - `StiGroupHeaderBand`: condición `{PROC_GET_DEPREC_BIENES_XFECHA.AGRUPACION}`.
   - `StiGroupHeaderBand`: condición `{...SUBGRUPO}`.
   - `StiDataBand`: las 15 columnas.
   - `StiGroupFooterBand` de subgrupo: "Total por {SUBGRUPO}" con las 4 sumas.
   - `StiGroupFooterBand` de agrupación: "Total por {AGRUPACION}" con las 4 sumas.
6. Formato horizontal, como la imagen.

Los ejemplos del formulario no traen bandas de grupo: su estructura se calca del formato de
Stimulsoft 2020. Si el reporte no abre o los grupos no cortan bien, el desarrollador lo ajusta en
el diseñador (`abrir_vista_previa_reporte`) y se sigue desde `obtener_json_reporte`. La captura
visual se hace una sola vez y con permiso.

## Risks / Trade-offs

- [`XLSX` (SheetJS) no cargado en el runtime] -> Aviso con `BSAlert`. Se verifica en testing.
- [Bandas de grupo sin ejemplo en el repo] -> Validación visual con el desarrollador y ajuste en el
  diseñador si hace falta.
- [Columnas como texto en el dataset del reporte] -> Las sumas convierten a número en la expresión.
  Se verifica contra los totales de la grilla.
- [Agrupación filtrada por descripción] -> Si se repitiera una descripción, el filtro traería las
  dos agrupaciones. Hoy son únicas.
- [Bienes con `COD_EMPRESA` nulo no aparecen] -> Es el comportamiento aceptado con empresa
  obligatoria.
