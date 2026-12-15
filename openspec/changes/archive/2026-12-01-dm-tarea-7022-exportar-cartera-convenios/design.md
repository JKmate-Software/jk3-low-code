## Context

Ver proposal.md (Why). Estado actual del formulario `111161005-facturacion_convenio_fact_individual`:

```
Actualizar ─► PROC_GENERAR_FILTRO (GENERADOR) ─► PROC_GEN_SEMIFIL_FACTCONV_XEZ ─► SEMI_FILTRO_FACT_CONVENIOS
              (solo devuelve cantidad/total; la carga de GRILLA_SOLAPA_CUOTAS está comentada en LlenarGrilla)
ARCHIVO_CSV ─► FileReader dataURL ─► atob ─► guardarDatosSemiTemp ─► ImportarCSVsemiFactConv
              (PROC_IMP_CSV_SEMI_FACT_CONV: split por \n y ';', fila 1 descartada, 9 columnas por posición,
               cast implícito texto→DATE/NUMERIC)
Preparar ─► PROC_PREPARAR_FACT_CONVENIO   Tildar ─► PROC_TILDAR_FAC_CONVENIOS + PagosSinIdentiFactConv
```

- `ListarSemiFiltroTempFactConv` (`LIST_SEMI_FILTRO_FACT_CONVENIOS(@PGENERADOR)`) ya devuelve todo lo necesario para
  la grilla y la exportación: `SELECCION`, `COD_CONFIGURACION`, `CLIENTE`, `FECHA_VENCIMIENTO`, `NRO_DOCUMENTO`,
  `MONTO`, `COD_CREDITO`, `CODIGO_EXTERNO_2`, entre otros.
- `seleccionarItems(resultados)` espera el array de filas; `LISTAR_TODOS_CHANGE`/`SOLO_TILDADOS_CHANGE` la llaman sin
  argumentos (TypeError).
- `XLSX` (SheetJS) está cargado globalmente por la plataforma (`api/cFuncionesGrillas.js`, `api/cWebapiJKMT.js`,
  `generateAsExcel` del formulario).
- En `PROC_TILDAR_FAC_CONVENIOS`, si `FECHA` viene informada, el pago se aplica solo a cuotas que vencen en ese mes.
  Por eso exportar `FECHA` = vencimiento hace que el cruce sea por cuota.

## Goals / Non-Goals

**Goals:** ida y vuelta Excel → importación sin errores con los tres criterios de búsqueda; grilla de cuotas
visible a demanda; sin cambios de base.

**Non-Goals:** guardar una foto de la cartera informada; corregir la concurrencia de `TEMP_FACT_CONVENIOS`; cambiar
el algoritmo de cruce o imputación; aplicar la bonificación del convenio al importe exportado.

## Decisions

### D1. Todo en JavaScript del formulario, sin SP nuevo
La exportación es una proyección 1:1 de columnas que ya devuelve `ListarSemiFiltroTempFactConv`, y la importación de
`.xlsx` es una conversión de formato al CSV que ya procesa `PROC_IMP_CSV_SEMI_FACT_CONV`. No hay lógica de negocio
nueva, así que BD-01 no se ve afectada.
*Alternativa descartada:* un SP que devuelva las filas ya en el layout de importación. Duplica
`LIST_SEMI_FILTRO_FACT_CONVENIOS` y obliga a crear y linkear un webservice, para un mapeo de columnas.

### D2. El `.xlsx` se convierte al mismo CSV en el cliente
`ARCHIVO_CSV_CHANGE` detecta la extensión. Para `.xlsx` lee el archivo con `XLSX.read(..., {type: "array"})`. Sin
`cellDates`, una celda de fecha llega como número de serie y se convierte con `XLSX.SSF.parse_date_code`, sin que la
zona horaria corra el día. Después toma la primera hoja con `XLSX.utils.sheet_to_json(ws, {header: 1, raw: true, defval: ""})` y arma
el texto CSV que hoy se manda a `guardarDatosSemiTemp`: encabezado + filas, separador `;` y `\n`. Para `.csv` se
mantiene el camino actual (`readAsDataURL` + `atob`), sin tocarlo. El SP no se modifica.

Normalización por columna (función nueva en `FORM_SCRIPTS.js`, p. ej. `normalizarFilaImportacion`):
- **FECHA (col 3):** un número (serial de Excel) se convierte con `XLSX.SSF.parse_date_code`. Un texto se interpreta
  con `moment(valor, ["YYYY-MM-DD", "DD/MM/YYYY", "D/M/YYYY"], true)`. Si no hay valor o no es una fecha válida, queda vacío: el SP lo toma como `NULL` y el cruce se hace sin mes.
- **IMPORTE (col 5):** un número se usa tal cual. Un texto se limpia: si tiene coma decimal, se quitan los puntos de
  miles y la coma pasa a punto. Si no se puede interpretar, se informa como fila con error, igual que una fecha
  inválida, para no importarla en 0 sin avisar.
- **Textos (cols 2, 4, 9):** `trim` y se reemplaza `;` y saltos de línea por espacio.
- Filas sin datos en las 9 columnas: se descartan.

**Ninguna columna puede ir vacía en el CSV** (decisión tomada en la implementación; se eligió no modificar
`PROC_IMP_CSV_SEMI_FACT_CONV`). `SPLIT_STRING` devuelve `''` para una columna vacía y `CAST('' AS INTEGER/DATE/NUMERIC)`
falla con *Conversion error from string ""*. Por eso la normalización completa todas las columnas:
- `COD_CONFIGURACION` vacío → `0`. Con los criterios Nro. documento y Código externo 2, `PROC_PREPARAR_FACT_CONVENIO`
  lo pone en NULL. Con Certificado, la fila sale como "no existe", igual que hoy un certificado inexistente.
- `COD_CREDITO` y `SALDO_CLIENTE` → `0`, ignorando lo que traiga el archivo: `PROC_PREPARAR_FACT_CONVENIO` los pisa
  (NULL y 0) en los tres criterios.
- `ORDEN_INTERNO` → número negativo correlativo por fila (`-1`, `-2`...), ignorando lo que traiga el archivo. No puede
  ir NULL. Es único dentro del archivo, que es lo que necesita `PROC_TILDAR_FAC_CONVENIOS` para cargar el saldo a
  favor en una sola fila. Al ser negativo no choca con los valores positivos del generador que asigna
  `PROC_PREPARAR_FACT_CONVENIO` a otras importaciones. La tabla no tiene PK ni índice único.
- `IMPORTE` vacío → `0`.
- `FECHA` vacía o inválida: no hay valor neutro, porque cualquier fecha restringe la imputación a ese mes. La
  importación se cancela y se informan las filas con problema. Las cuotas exportadas siempre tienen vencimiento, así
  que esto solo puede pasar si la entidad edita el archivo.

El archivo **exportado** sí deja vacíos `COD_CREDITO` (sin crédito), `SALDO_CLIENTE` y `ORDEN_INTERNO`: es
para la entidad y el relleno lo hace la importación. El camino CSV no pasa por esta normalización y sigue como hoy,
con la misma restricción de no tener columnas vacías intermedias.

*Alternativa descartada:* un parser de Excel del lado servidor (`WebapiJKMT`). Infraestructura nueva para un archivo
de 4 MB como máximo.

### D3. Exportación con fecha como texto y layout fijo
`exportarCartera()` llama a `ListarSemiFiltroTempFactConv` y arma un array de arrays: encabezado fijo + una fila por
cuota en el orden de D2. Después usa `XLSX.utils.aoa_to_sheet` y `XLSX.writeFile`. `FECHA` se escribe como texto
`YYYY-MM-DD` (EVT-03: formato de envío) para que Excel no la reinterprete según la configuración regional. Si la
entidad la convierte a fecha igual, D2 la vuelve a leer. `IMPORTE` va como número. Nombre del archivo:
`Cartera_<entidad>_<YYYYMMDD>.xlsx`, tomando la entidad de `searchConvenio` sin caracteres inválidos.
No se reutiliza `eliminarDatosInnecesarios`/`generateAsExcel`, porque dependen de las columnas visibles de una
grilla y el layout tiene que ser fijo.

### D4. Grilla: una sola función de carga
Función nueva `cargarGrillaCuotas(soloTildados)` en `FORM_SCRIPTS.js`:
- Valida que haya `GENERADOR` (`$("#GENERADOR_HIDDEN").val()`); si no hay, muestra "Falta Actualizar los datos".
- Llama a `ListarSemiFiltroTempFactConv` con un objeto de parámetros propio (EVT-02).
- Si `soloTildados` es verdadero, filtra `SELECCION == 1`.
- Llena la grilla con `FuncionesGrillas.llenarGrillaConPost`; en su callback llama a `seleccionarItems(filas)` y
  `cargarTotales()`.
- Las fechas se formatean controlando el vacío (EVT-03, excepción de grilla de solo lectura, como ya hace el
  formulario).

Los eventos solo invocan esta función:
- `BTN_VER_CUOTAS_CLICK` → `cargarGrillaCuotas(false)` y marca `LISTAR_TODOS`.
- `LISTAR_TODOS_CHANGE` → `cargarGrillaCuotas(false)`.
- `SOLO_TILDADOS_CHANGE` → `cargarGrillaCuotas(true)`.

Ajuste en `seleccionarItems`: los índices que recibe `FuncionesGrillas.seleccionar(i, ...)` corresponden a las filas
efectivamente cargadas.

### D5. Ubicación y habilitación de los botones
`BTN_VER_CUOTAS` y `BTN_EXPORTAR_CARTERA` (BUTTON, `COD_TIPO_CONTROL` 25) van dentro del contenedor de los radios
`CONTROL_FORM_1117410098`, con `RESPONSIVE` `col-md-2`. `DIV_BOTONES` ya tiene tres controles `col-md-4`.
- `FORM_ONLOAD` y `limpiarform` los deshabilitan.
- `LlenarGrilla` los habilita en el callback de éxito de `PROC_GEN_SEMIFIL_FACTCONV_XEZ`.

### D6. Etiqueta y filtro del control de archivo
- La etiqueta de `ARCHIVO_CSV` pasa de "Subir archivo CSV (1)" a "Subir archivo (1)", con `modificar_control`.
- El filtro de archivos se fija desde `FORM_ONLOAD` con `$("#ARCHIVO_CSV").attr("accept", ".csv,.xlsx")`. Hoy el
  control no expone esa propiedad en `form.json`.
- El nombre del control no cambia, para no tocar `limpiarform` ni otros eventos.

### D7. Fechas agrupadas por período (agregado 2026-12-01)
Dentro de `DIV_FECHAS` (`col-md-6`) los cuatro campos son `col-md-6` y hoy tienen `ORDEN` Zona 1, Desde 2, Desde ant. 3,
Hasta 4, Hasta ant. 5. Resultado: la primera fila es Desde | Desde ant. y es fácil cargar el "hasta" en "Desde ant."
(pasó en la prueba de publicacion2). Se cambia solo el orden con `mover_control` (recordar que deja el control *antes*
del indicado): Desde 2, Hasta 3, Desde ant. 4, Hasta ant. 5. Así quedan las filas Desde | Hasta y Desde ant. | Hasta
ant. No cambian nombres, `RESPONSIVE` ni eventos.
*Alternativa descartada:* sub-contenedores por período. Agrega controles para lo que resuelve el orden.

### D8. Preparar y Tildar asincrónicos, con pantalla de carga y mensaje de paso siguiente (agregado 2026-12-01)
Hoy `BTN_PREPARAR_TABLAS_CLICK` y `BTN_TILDAR_CUOTAS_CLICK` llaman a los webservices en modo **sincrónico**
(`asincrono = false`). Con una llamada sincrónica el navegador no repinta, así que un `$("#GIFCARGANDO").show()` antes
no se vería. Por eso:
- Se pasan a asincrónicos y encadenados por callback, con la lógica en funciones nuevas de `FORM_SCRIPTS.js`
  (`prepararTablas()`, `tildarCuotas()`); los eventos solo las llaman.
- `GIFCARGANDO` se muestra al empezar y se oculta en el último callback de éxito o en cualquier callback de error.
- **Preparar:** `PROC_PREPARAR_FACT_CONVENIO` → arma el detalle de observaciones (lógica actual) → `cargarTotales()` →
  mensaje. La llamada siguiente a `ListarSemiFiltroTempFactConv` se elimina (se comenta): su resultado no se usaba,
  la carga de la grilla está comentada y solo servía para disparar `cargarTotales()`. Hoy el mensaje solo sale si el SP
  devuelve filas; pasa a salir siempre.
- **Tildar:** `TildarFacConvenios` → `ListarSemiFiltroTempFactConv` (llena la grilla de cuotas y marca tildadas, como
  hoy) → `PagosSinIdentiFactConv` (llena "No encontrados") → `cargarTotales()` → mensaje. Hoy el mensaje de éxito sale
  antes de que se carguen las grillas; pasa al final. Se marca `LISTAR_TODOS`, para que los radios queden coherentes
  con lo que muestra la grilla.
- Mensajes (`BSAlert`, también en `txtProgreso`):
  - Preparar: "Tablas preparadas. Siguiente paso: Tildar Cuotas (3)." Con observaciones: se agrega "Hay N registros con
    observaciones: revisalos en la solapa Observaciones."
  - Tildar: "Cuotas tildadas. Revisá las solapas Cuotas y No encontrados y, si está todo bien, generá la factura."
- **Corrección incluida:** el detalle de observaciones de Preparar se asigna con `$("memoObservaciones")` (falta `#`),
  así que nunca llega al campo. Se corrige a `$("#memoObservaciones")`, porque el mensaje nuevo remite a esa solapa.
- `cargarTotales()` es sincrónica (`false`) y se mantiene así: se llama al final, cuando la pantalla de carga ya se ve.
- El código anterior de ambos eventos queda comentado con fecha y tarea (convención).

### D9. Actualizar: ubicación, validación de fechas y mensaje (agregado 2026-12-01)
- **Ubicación:** `CON_CREDITOS` (`111749828`) y `BTN_ACTUALIZAR` (`11116204`) pasan de `DIV_SELECT` a
  `DIV_FECHAS` (`11116264`), después de `FECHA_HASTA_ANT`, con `mover_control` pasando siempre
  `nuevoContenedorPadreId`. La tool ubica el control *antes* del indicado y `FECHA_HASTA_ANT` no tiene un hermano
  posterior, así que se verifica el `ORDEN` resultante en BD; si los dos controles no quedan al final, se corrige
  moviendo `FECHA_HASTA_ANT` antes de `CON_CREDITOS`. `RESPONSIVE` sin cambios (`col-md-4` y `col-md-6`: entran en
  una fila).
- **Afectación revisada:** ningún evento usa `DIV_SELECT` ni `DIV_FECHAS`; `#CON_CREDITOS` se usa por ID en
  `LlenarGrilla` y en `FORM_ONLOAD` (precompilador `PRJ_TEPIC`), y `#BTN_ACTUALIZAR` solo en su click. Lo que se
  oculta o muestra según el tipo de facturación (`DIV_CONDICION_VENTA`, contenedor de `TIPO_COBRO`) sigue en
  `DIV_SELECT`. Los HTMLBOX no tienen estilos ni selectores.
- **Validación (`BTN_ACTUALIZAR_CLICK`):** hoy frena solo si las dos fechas principales están vacías. Pasa a exigir
  Desde y Hasta (`validarFechasActualizar`). Con un rango incompleto el SP corre y devuelve 0 cuotas sin avisar (caso
  visto en publicacion2). El período anterior queda sin validar: `FORM_ONLOAD` con `PRJ_TEPIC` precarga solo "Fecha
  desde ant." y exigirlo completo bloquearía Actualizar en Tepic (decisión del desarrollador, 2026-12-01).
- **Mensaje (`LlenarGrilla`):** en el callback de `PROC_GEN_SEMIFIL_FACTCONV_XEZ`, con `resultados[0].CANTIDAD` y
  `TOTAL` (montos con `formatearMonto`). Con 0 cuotas, `habilitarBotonesCartera(false)`. También en `txtProgreso`.
- El código anterior que se reemplace queda comentado con fecha y tarea.

## Risks / Trade-offs

- [La entidad guarda el Excel como `.xls` u otro formato] → el formato no se acepta y se muestra un mensaje
  (spec). Si el cliente lo necesita, se agrega `.xls`: `XLSX.read` también lo lee.
- [Excel guarda el documento con ceros a la izquierda perdidos (`NRO_DOCUMENTO`, `CODIGO_EXTERNO_2` numéricos)] → se
  exportan como celdas de texto. En código externo 2, `PROC_TILDAR_FAC_CONVENIOS` ya compara con `lpad` para la
  entidad 4. Para el resto, documentarlo en la prueba de ida y vuelta.
- [Cartera grande: la grilla tarda en cargar] → la carga es a demanda; Actualizar no cambia.
- [Concurrencia en `TEMP_FACT_CONVENIOS`] → fuera de alcance (proposal, Impact). Solo afecta a la versión de los
  SPs de DESARROLLO: en publicacion2, Preparar y Tildar trabajan sobre las tablas `SEMI_*` separadas por corrida, así
  que no aplica. Falta confirmar que la base de Ramón Oviedo tenga esa misma versión.
- [Supuestos de importe bruto, deuda actual y toda la cartera] → si el cliente responde distinto, `jkmate-update`.

## Migration Plan

Solo formulario: se despliega con el envío del formulario (VCS). Rollback: volver a la versión anterior de los
eventos (los `.js` quedan versionados en BD por `COD_MODIFICACION`); los dos botones nuevos se pueden eliminar con
`eliminar_control`.
