## 1. Base de datos

- [ ] 1.1 Aplicar `db-scripts/presentaciones_facturas/pendientes/proc_get_entidades_pres_fact.sql` (SP nuevo `PROC_GET_ENTIDADES_PRES_FACT`) en DESARROLLO con el flujo de `jkmate-apply`; verificar con `SELECT FIRST 5 * FROM PROC_GET_ENTIDADES_PRES_FACT` que devuelve `COD_CLIENTE`, `COD_ENTIDAD` y `NOMBRE` ordenados por nombre

## 2. Formulario y webservices

- [ ] 2.1 Crear el formulario `presentaciones_facturas` con `crear_formulario` (sin `NOMBRE_TABLA`, categoría equivalente a Procesos periódicos / Presentaciones; buscar la subcategoría con `listar_categorias_proceso`/`listar_subcategorias_proceso`); verificar que aparece la carpeta `JK3-ADA/Forms/<codProceso>-presentaciones_facturas/` y leer su `AGENTS.md`
- [ ] 2.2 Crear y linkear con `crear_webservice_desde_procedure` los webservices `PROC_GET_ENTIDADES_PRES_FACT`, `PROC_GET_TIPO_COMP_X_TCUSUMOD`, `PROC_GET_TALONARIOS_ACT_X_TC`, `PROC_GET_MOTIVOS_RECHAZOS`, `PROC_GET_FACTURAS_A_PRESENTAR`, `PROC_GET_FACTURAS_PRESENTADAS`, `PROC_GENERAR_FILTRO`, `PROC_INS_TABLA_TEMP_FILCOMP_ADC`, `PROC_INS_TABLA_TEMP_FILCOAD_CL1`, `PROC_INS_PRESENTACION_FACT`, `PROC_UPD_PRESENTACION_FACT`; verificar sus parámetros con `consultar_parametros_webservice`, que figuran en `dependencias/dependencias.json`, y confirmar con una consulta que `PROC_GET_TIPO_COMP_X_TCUSUMOD` devuelve para un usuario de prueba los mismos tipos que `TIPOS_COMP_USUARIOS_ASIG` con `TIPO_COMPROBANTE='Remito Presentación Fac.'` (definir el valor de `PMODULO`)
- [ ] 2.3 Crear el browser `BROW_PRESENTACIONES_FACTURAS` con `crear_browser` (SQL `SELECT * FROM PRESENTACIONES_FACTURAS WHERE COD_CLIENTE = :COD_CLIENTE`), parámetro de entrada con `agregar_parametro_entrada_browser`, columnas de salida con `agregar_columna_salida_browser` (código, número y talonario de presentación, fecha) y linkearlo con `linkear_browser_formulario`; verificar con `consultar_browser_por_nombre`
- [ ] 2.4 Crear el browser `BROW_FACTURAS_LIBRES_CLIENTE` con `crear_browser` (comprobantes del `COD_CLIENTE` con tipo `Factura` sin `SERVICIO_SEPELIO_ENTIDADES`, condición del documento de Sebastian), parámetro de entrada, columnas de salida (talonario, número, fecha, total, observaciones) y `linkear_browser_formulario`; verificar con `consultar_browser_por_nombre`

## 3. Controles de cabecera

- [ ] 3.1 Con `crear_control`: SELECT fijo (15) de modo (Nueva / Modificar), SELECT AJAX (17) de entidad (`PROC_GET_ENTIDADES_PRES_FACT`), de tipo de comprobante (`PROC_GET_TIPO_COMP_X_TCUSUMOD`) y de talonario (`PROC_GET_TALONARIOS_ACT_X_TC`), fecha de presentación, etiqueta de número de comprobante, total (`jk_Moneda`, CTRL-02) y botones Buscar facturas, + Factura libre, Buscar presentación, Guardar y Exportar a Excel, con anchos solo por `RESPONSIVE`
- [ ] 3.2 Compilar con `compilar_y_previsualizar` (`exitoso: true`) y verificar en frío en `form.json` el `COD_TIPO_CONTROL` de cada control, el `DATASET` (base64) de los SELECT AJAX y las clases

## 4. Grilla de facturas

- [ ] 4.1 Crear la SELGRID (20) con `crear_control` y sus columnas con `agregar_columna_grilla` según design D3 (Sel checkbox, Total con `jk_Numero`, Motivo Rechazo como combo con `PROC_GET_MOTIVOS_RECHAZOS`, Fecha Rechazo como fecha, `COD_SERVICIO_SEPELIO`/`COD_COBERTURA` ocultas)
- [ ] 4.2 Compilar con `compilar_y_previsualizar` y verificar en frío en `form.json` cada `CONTROL_GRID_*` (campo, tipo, clase, visibilidad)

## 5. Eventos

- [ ] 5.1 `crear_evento_formulario` (`FORM_ONLOAD` + `SCRIPT`): cargar opciones del modo, fecha del día, estado inicial "Nueva"; funciones para cambiar de modo (mostrar/ocultar botones y columnas de rechazo, vaciar grilla/total/número), recalcular total y habilitar Guardar; verificar en la vista previa que al cambiar de modo se ven los botones y columnas que corresponden
- [ ] 5.2 Eventos `onSelectItem` (`crear_evento_control`, confirmando el tipo en `skills/esquema-eventos.json`) de entidad (vaciar grilla) y tipo de comprobante (recargar talonarios); verificar en la vista previa que el combo de talonarios cambia con el tipo
- [ ] 5.3 Buscar facturas (`PROC_GET_FACTURAS_A_PRESENTAR` con `PCOD_CLIENTE`, `PCOD_ENTIDAD`, `PCOD_USUARIO`; tildado según `SELECCION`), + Factura libre (`BROW_FACTURAS_LIBRES_CLIENTE`, sin duplicados, fila tildada) y Exportar a Excel de la grilla visible (confirmar el mecanismo de exportación de SELGRID); verificar con una entidad real de DESARROLLO que la búsqueda trae sus facturas y que el total cambia al tildar
- [ ] 5.4 Edición por modo: en Nueva solo Sel editable; en Modificar solo Fecha/Motivo/Observación de rechazo editables (eventos de columna con `crear_evento_columna_grilla`, confirmando el tipo de evento en `skills/esquema-eventos.json`); verificar en la vista previa
- [ ] 5.5 Buscar presentación: validar entidad, abrir `BROW_PRESENTACIONES_FACTURAS`, cargar `PROC_GET_FACTURAS_PRESENTADAS` y completar tipo, talonario, fecha y número desde la primera fila; verificar con una presentación existente en DESARROLLO
- [ ] 5.6 Guardar (design D4): validar cabecera, `PROC_GENERAR_FILTRO`, llamadas encadenadas a la temporal y definitivo (`PROC_INS_PRESENTACION_FACT` en Nueva, mostrando `NRO_COMPROBANTE_PRESENTACION` y deshabilitando Guardar; `PROC_UPD_PRESENTACION_FACT` en Modificar), mensajes con `BSAlert`; releer en frío cada `.js` creado contra el código enviado
- [ ] 5.7 Compilar con `compilar_y_previsualizar` (`exitoso: true`) y verificar en frío `form.html` y los archivos de `eventos/`

## 6. Pruebas funcionales (DESARROLLO, datos reales)

- [ ] 6.1 Modificar: abrir una presentación existente, cargar un rechazo, guardar y verificar con `SELECT` en `DET_PRESENTACIONES_FACTURAS` (`FECHA_RECHAZO`, `COD_MOTIVO_RECHAZO`, `OBSERVACION_RECHAZO`, `COD_USUARIO_RECHAZA`) y que la factura rechazada vuelve a salir en Buscar facturas
- [ ] 6.2 **Bloqueada hasta que Sebastian corrija `PROC_INS_PRESENTACION_FACT`.** Nueva: presentar facturas de sepelio y una libre, guardar y verificar con `SELECT` la cabecera en `PRESENTACIONES_FACTURAS`, el detalle en `DET_PRESENTACIONES_FACTURAS`, el comprobante de presentación en `COMPROBANTES` y que esas facturas ya no salen en Buscar facturas

## 7. Testing automatizado (Playwright)

- [ ] 7.1 Agregar el formulario a `playwright/formularios.json` (smoke genérico, sin spec puntual) y correr `npm test -- -g "presentaciones_facturas"` desde el toolchain de `playwright/README.md`; verificar verde

## 8. Verificación manual

- [ ] 8.1 Layout en ambos modos y archivo Excel exportado: confirmación del desarrollador con captura
