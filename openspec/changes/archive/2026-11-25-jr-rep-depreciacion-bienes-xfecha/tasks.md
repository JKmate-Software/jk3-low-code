# Tasks

## 1. Preparación

- [x] 1.1 Confirmar que el formulario está montado en el VFS
  (`Z:\DESARROLLO\JK3-ADA\Forms\112335185-rep_depreciacion_bienes_xfecha\`) y asignado al
  desarrollador. No usar `tomar_formulario_inspeccion`, que lo deja en solo lectura. Leer
  `AGENTS.md` y verificar en `skills/` los tipos de control (15, 17, 20, 25, 27), los eventos
  (`change`, `click`, `onLoad`, `SCRIPTS`) y las firmas de `ReporteJKMT`, `WebserviceJKMT` y
  `FuncionesGrillas`.

## 2. Base de datos (design D1)

- [x] 2.1 Crear los SP `PROC_GET_DEPREC_BIENES_XFECHA` y `PROC_GET_AGRUP_BIENES_USO` con
  `db-scripts/rep_depreciacion_bienes_xfecha/pendientes/PROC_GET_DEPREC_BIENES_XFECHA.sql` y
  `.../PROC_GET_AGRUP_BIENES_USO.sql`, con la confirmación del desarrollador según `jkmate-apply`.
  Verificar que los dos existen en `RDB$PROCEDURES` y que los scripts quedaron en `aplicados/`.
- [x] 2.2 Probar con un `SELECT` en DESARROLLO:
  - `PROC_GET_DEPREC_BIENES_XFECHA(..., 0, '')` devuelve las mismas filas que
    `PROC_GET_AMORTIZACION_X_FECHA` con las mismas fechas y empresa;
  - con la agrupación 93 y 'ACTIVO', todas las filas cumplen los dos filtros;
  - no trae `SELECCION`, `COD_TALONARIO` ni `EXISTE`;
  - `PROC_GET_AGRUP_BIENES_USO` empieza con (0, 'CUALQUIERA').
- [x] 2.3 Agregar a `PROC_GET_DEPREC_BIENES_XFECHA` las salidas `RANGO_DESDE` y `RANGO_HASTA` (eco de
  `FECHA_DESDE` y `FECHA_HASTA`) para la línea "Desde ... hasta ..." del reporte, con
  `db-scripts/rep_depreciacion_bienes_xfecha/pendientes/PROC_GET_DEPREC_BIENES_XFECHA-rango.sql`
  (respaldo en `rollback/PROC_GET_DEPREC_BIENES_XFECHA-rango-rollback.sql`), con la confirmación del
  desarrollador según `jkmate-apply`. Verificar con un `SELECT` que las dos columnas traen las fechas
  pedidas y que el webservice 112335652 las devuelve.

## 3. Webservices y reporte (design D6)

- [x] 3.1 Crear los webservices de `PROC_GET_DEPREC_BIENES_XFECHA` y `PROC_GET_AGRUP_BIENES_USO`
  con `crear_webservice_desde_procedure(112335185, ...)`. Linkear `PROC_GET_EMPRESAS` (100801149)
  con `linkear_webservice_formulario`. Verificar con `listar_webservices_del_formulario` y
  `consultar_parametros_webservice` (5 parámetros y 0 parámetros).
- [x] 3.2 En el reporte 1123320, `quitar_webservice_reporte` de 112335651 y
  `agregar_webservice_reporte` de `PROC_GET_DEPREC_BIENES_XFECHA`. Después,
  `linkear_reporte_formulario`. Verificar con `listar_webservices_del_reporte(1123320)` y
  `listar_reportes_del_formulario`.

## 4. Controles (design D2, D3)

- [x] 4.1 Eliminar con `eliminar_control` `CONTROL_FORM_112333178` y `CONTROL_FORM_112333179`.
- [x] 4.2 Crear con `crear_control` `ddlEmpresa`, `txtFechaDesde`, `txtFechaHasta`, `ddlAgrupacion`
  y `ddlEstado`, con las propiedades de D2.
- [x] 4.3 Crear con `crear_control` `btnConsultar`, `btnVerReporte` y `btnExcel`.
- [x] 4.4 Crear con `crear_control` `grdBienes` (SELGRID 20, `col-md-12`). Agregar las 17 columnas
  de D3 con `agregar_columna_grilla` + `modificar_columna_grilla` (`TITULO`, `CAMPO`, `jk_Numero`
  en las numéricas, `CLAVE_PRIMARIA` en `COD_ARTICULO`).

## 5. Eventos (design D4, D5)

- [x] 5.1 Crear con `crear_evento_formulario` `SCRIPTS` con `validarFiltros`, `armarParams`,
  `primerDiaMes`, `consultar`, `verReporte` y `exportarExcel`, sin `fetch`, `$.ajax` ni
  `XMLHttpRequest`.
- [x] 5.2 Crear con `crear_evento_formulario` `onLoad`, que carga las fechas por defecto y las
  opciones de `ddlEstado`.
- [x] 5.3 Crear con `crear_evento_control` `change` de `txtFechaDesde` y `click` de
  `btnConsultar`, `btnVerReporte` y `btnExcel`.
- [x] 5.4 Compilar con `compilar_y_previsualizar(112335185)` y esperar `exitoso: true`; cubre la
  tanda de los grupos 4 y 5. Releer en frío:
  - `form.json`: los 9 IDs nuevos con sus tipos y propiedades, las 17 columnas, y que ya no están
    los dos botones viejos;
  - `form.html`: los tags y los eventos enganchados;
  - `eventos/*.js`: el código completo de cada evento.
- [x] 5.5 Reescribir `exportarExcel` en el evento `SCRIPTS` existente para usar SheetJS según D5
  (`rep_depreciacion_fechas.xlsx`, hoja "Depreciacion", control de `typeof XLSX`, aviso sin filas,
  `callbackError`), escribiendo el código completo del evento. Compilar con
  `compilar_y_previsualizar(112335185)`, esperar `exitoso: true` y releer en frío el `.js` contra el
  original: que el resto de las funciones siga igual y que ya no quede `WebapiJKMT.exportar`.
- [x] 5.6 Editar el `.js` del evento `onLoad` existente, escribiendo el código completo, para
  agregar `FuncionesGrillas.ocultarSeleccion('grdBienes');` antes de cualquier llenado de la grilla
  (design D3). Compilar con `compilar_y_previsualizar(112335185)`, esperar `exitoso: true` y releer
  en frío el `.js` contra el original: que los valores por defecto y las opciones de `ddlEstado`
  sigan igual.

## 6. Diseño del reporte (design D7)

- [x] 6.1 Cargar en 1123320 con `modificar_json_reporte` el contenido de
  `skills/plantilla-estandar-reporte-stimulsoft.json` tal cual. Verificar con
  `obtener_json_reporte`.
- [x] 6.2 Agregar el dataset `PROC_GET_DEPREC_BIENES_XFECHA` y las bandas de D7 (título, rango,
  encabezado de columnas, grupos por agrupación y subgrupo, datos y totales) con
  `modificar_json_reporte`. Verificar con `obtener_json_reporte` que el JSON es válido y que los
  bindings apuntan a columnas reales del dataset.
- [x] 6.3 Con permiso del desarrollador, una sola captura con `capturar_vista_previa_reporte`, o
  revisión del desarrollador en el diseñador. Contrastar contra `imagen.png` y que el desarrollador
  confirme el diseño.
  - 2026-11-25: anchos de columna con separación de 0,1 cm y ajuste de línea corregido
    (`TextOptions.WordWrap`, `CanGrow`, `GrowToHeight`; el `WordWrap` suelto se ignoraba).
    Respaldos en `respaldo-RPT-1123320-antes-anchos.json` y `...-antes-cangrow.json`. El desarrollador
    lo revisó en la vista previa (`pdf-anchos-nuevos.png`, `rev titulos.png`) y aprobó el diseño.

## 7. Testing automatizado (Playwright)

- [ ] 7.1 Agregar a `playwright/formularios.json` la entrada de `rep_depreciacion_bienes_xfecha`
  (`codProcesoSistema` 112335185, `excluirDelRitualGenerico: false`, sin `specPuntual`). Correr
  `npm test -- -g "rep_depreciacion_bienes_xfecha"` con el toolchain de `playwright/README.md`
  (nunca `npm install` dentro de `playwright/`) y verificar que pasa.
  - POSTERGADA (2026-11-25, a pedido del desarrollador): la entrada ya está en
    `formularios.json`, pero en esta máquina no está instalado `@playwright/test` ni existe
    `playwright/local/DESARROLLO.json`. Se corre cuando esté instalado el toolchain.

## 8. Verificación manual

- [x] 8.1 En la vista previa, verificar:
  - los valores por defecto de los filtros;
  - que el 15 de un mes se ajusta al 1;
  - los mensajes de validación;
  - que `btnConsultar` llena `grdBienes` y que, con agrupación y estado, la grilla respeta los
    filtros;
  - que `grdBienes` no muestra la columna de selección.

  Confirmación del desarrollador.
- [x] 8.2 Verificar que `btnVerReporte` abre el PDF agrupado y que sus totales por subgrupo y por
  agrupación coinciden con la suma de la grilla para los mismos filtros. Confirmación del
  desarrollador.
- [x] 8.3 En testing, verificar que `btnExcel` descarga `rep_depreciacion_fechas.xlsx` (hoja
  "Depreciacion") sin `SELECCION`, `COD_TALONARIO` ni `EXISTE`, que avisa si no hay filas, o que
  muestra el aviso si no está `XLSX`. Confirmación del desarrollador.
  - 2026-11-25: el desarrollador confirmó 8.1, 8.2 y 8.3 (evidencia en la carpeta del change:
    `rep_depreciacion_fechas.xlsx`, `sin filas.png`, `totales pdf.png`).

## Workflow follow-up

- Archivar con `jkmate-archive`.
