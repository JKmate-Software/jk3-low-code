Formulario: `JK3-ADA/Forms/111161005-facturacion_convenio_fact_individual/` (formId 111161005). Sin scripts de BD.
Antes de editar eventos, confirmar que el formulario está tomado (`jkmate-form-checkout`): sin eso, la escritura de
`.js` no llega a la BD.

## 1. Controles nuevos y ajuste del control de archivo

- [x] 1.1 `crear_control` BUTTON (`COD_TIPO_CONTROL` 25) `BTN_VER_CUOTAS`, texto "Ver cuotas", `RESPONSIVE`
      `col-md-2`, dentro de `CONTROL_FORM_1117410098` (contenedor de `LISTAR_TODOS`/`SOLO_TILDADOS`). Verificar
      que la respuesta trae el ID y el padre correctos.
- [x] 1.2 `crear_control` BUTTON `BTN_EXPORTAR_CARTERA`, texto "Exportar cartera", `RESPONSIVE` `col-md-2`, en el
      mismo contenedor. Si quedan mal ubicados, `mover_control` (deja el control ANTES del indicado). Verificar el
      orden en la respuesta.
- [x] 1.3 `modificar_control` sobre `ARCHIVO_CSV`: texto "Subir archivo (1)" (D6). Verificar en la respuesta de la
      tool.
- [x] 1.4 `compilar_y_previsualizar(111161005)` con `exitoso: true`. Después, lectura en frío: buscar
      `BTN_VER_CUOTAS`, `BTN_EXPORTAR_CARTERA` y `ARCHIVO_CSV` en `form.json` (padre, `RESPONSIVE`, texto) y en
      `form.html` (`<button ... id="BTN_VER_CUOTAS"`, `id="BTN_EXPORTAR_CARTERA"`).

## 2. Funciones compartidas en `eventos/111161005-FORM_SCRIPTS.js`

- [x] 2.1 Agregar `cargarGrillaCuotas(soloTildados)` (D4):
      - valida `GENERADOR_HIDDEN` ("Falta Actualizar los datos" si falta);
      - llama a `ListarSemiFiltroTempFactConv` con un objeto de parámetros propio;
      - filtra `SELECCION == 1` si corresponde;
      - formatea `FECHA_VENCIMIENTO` controlando el vacío;
      - llama a `llenarGrillaConPost` y en su callback a `seleccionarItems(filas)` y `cargarTotales()`.
      Revisar que `seleccionarItems` use índices de las filas cargadas. Verificar releyendo el archivo completo en
      frío contra el original: no debe faltar código existente.
- [x] 2.2 Agregar `exportarCartera()` (D3):
      - llama a `ListarSemiFiltroTempFactConv`;
      - si no hay filas, muestra un `BSAlert` y corta;
      - arma el encabezado fijo de 9 columnas y una fila por cuota (`FECHA` texto `YYYY-MM-DD`, `IMPORTE` = `MONTO`
        numérico, `SALDO_CLIENTE`/`ORDEN_INTERNO` vacíos, documento y códigos externos como texto);
      - genera el archivo con `XLSX.utils.aoa_to_sheet` + `XLSX.writeFile` y el nombre `Cartera_<entidad>_<YYYYMMDD>.xlsx`.
      Verificar con relectura en frío.
- [x] 2.3 Agregar `leerArchivoImportacion(archivo)` y `normalizarFilaImportacion(fila)` (D2):
      - `.xlsx`: `FileReader.readAsArrayBuffer` → `XLSX.read(..., {type: "array", cellDates: true})` → primera hoja
        `sheet_to_json({header: 1, raw: true, defval: ""})`;
      - normaliza fecha, importe, códigos y textos según D2 y descarta filas vacías;
      - arma el CSV `;`/`\n` con encabezado y llama a `guardarDatosSemiTemp(csv)`;
      - otra extensión que no sea `.csv`: muestra un `BSAlert` de formato no soportado y limpia el control.
      Verificar con relectura en frío.
- [x] 2.4 En `LlenarGrilla`, habilitar `BTN_VER_CUOTAS` y `BTN_EXPORTAR_CARTERA` en el callback de éxito de
      `PROC_GEN_SEMIFIL_FACTCONV_XEZ`. En `limpiarform`, deshabilitarlos. No borrar las líneas comentadas
      existentes. Verificar con relectura en frío.

## 3. Eventos

- [x] 3.1 Confirmar en `skills/esquema-eventos.json` que `click` (cod 2) está en `relaciones_controles` para el tipo
      25. Ya verificado en la propuesta; repetir si cambió el esquema.
- [x] 3.2 `crear_evento_control` `click` en `BTN_VER_CUOTAS`: `$("#LISTAR_TODOS").prop("checked", true);
      cargarGrillaCuotas(false);`. Verificar que aparece `eventos/111161005-<ID>-BTN_VER_CUOTAS_CLICK.js`.
- [x] 3.3 `crear_evento_control` `click` en `BTN_EXPORTAR_CARTERA`: `exportarCartera();`. Verificar que aparece el
      `.js`.
- [x] 3.4 Reescribir completos `LISTAR_TODOS_CHANGE.js` (`if ($(this).is(":checked")) cargarGrillaCuotas(false);`) y
      `SOLO_TILDADOS_CHANGE.js` (`... cargarGrillaCuotas(true);`). Releer en frío.
- [x] 3.5 En `ARCHIVO_CSV_CHANGE.js`, mantener las validaciones actuales (`filtro`, criterio tildado, 4 MB) y separar
      por extensión: `.csv` → camino actual (`readAsDataURL` + `atob`), `.xlsx` → `leerArchivoImportacion`. Releer
      en frío contra el original.
- [x] 3.6 En `FORM_ONLOAD.js`, deshabilitar `BTN_VER_CUOTAS` y `BTN_EXPORTAR_CARTERA`, y fijar
      `$("#ARCHIVO_CSV").attr("accept", ".csv,.xlsx")`. Releer en frío.
- [x] 3.7 `compilar_y_previsualizar(111161005)` con `exitoso: true`, aunque solo se hayan editado eventos existentes.
      Verificar en `form.json` que los eventos nuevos figuran en los dos botones.

## 4. Verificación funcional

- [x] 4.1 Grilla: Actualizar → la grilla queda vacía y los botones habilitados → "Ver cuotas" carga todas las cuotas
      con totales → "Solo tildados" / "Listar todos" funcionan sin errores en consola. Sin Actualizar, los radios
      muestran "Falta Actualizar los datos".
      *2026-12-01, publicacion2: OK (confirmado por el desarrollador).*
- [x] 4.2 Exportación: el `.xlsx` tiene encabezado, 9 columnas en orden, fechas `YYYY-MM-DD` como texto, importes
      numéricos y las tres claves. Con una cartera vacía, se muestra el mensaje y no se descarga nada.
      *2026-12-01, publicacion2: exportado de 54 filas verificado; cartera vacía → "La cartera generada no tiene
      cuotas para exportar."*
- [x] 4.3 Ida y vuelta, con cada criterio (Certificado, Nro. documento, Código externo 2): exportar → importar el
      mismo `.xlsx` → Preparar → Tildar. Resultado esperado: sin errores, todas las cuotas tildadas y "No
      encontrados" vacía.
      *2026-12-01, publicacion2, entidad 279 (54 cuotas): OK con Certificado (488324) y Nro. documento (488325).
      Código externo 2 pendiente: ningún contrato de esa base lo tiene cargado. Se prueba en la base de Ramón Oviedo.*
      *2026-12-01: caso Código externo 2 **anulado** por decisión del desarrollador. No hay datos para probarlo:
      en publicacion2 ninguna de las 8.507 filas de `CONFIG_CUOTAS_PERIODICAS` lo tiene cargado, y en la base de
      Ramón Oviedo tampoco hay datos. Queda sin verificar el cruce por Código externo 2; el export sí incluye la
      columna `CODIGO_EXTERNO_2`.*
- [x] 4.4 Excel editado: abrir el `.xlsx` en Excel (configuración es-AR), cambiar un importe a uno menor y borrar
      una fila, guardar e importar. Resultado esperado: fechas sin invertir día y mes, la cuota con monto parcial y
      la cuota borrada sin tildar.
      *2026-12-01, publicacion2 (488326), criterio Certificado: importe `2.554,00` en texto, fechas como serial de
      Excel y como `31/03/2025` en texto, una fila borrada. Resultado: 53 tildadas, 44526 con parcial 2554, 44527 sin
      tildar, total 271.741 (= 279.403 − 5.108 − 2.554).*
      *Casos de error (spec), mismo día: fila sin fecha → mensaje fila 5; importe `abc` → mensaje fila 6; `.txt` →
      "Formato no soportado". Ninguno importó nada. El filtro `accept` oculta el `.txt` en el selector.*
- [x] 4.5 Regresión CSV: importar un `.csv` con el formato actual y confirmar que el resultado es el mismo que antes
      del cambio.
      *2026-12-01: OK, verificado por el desarrollador en la base de Ramón Oviedo con un `.csv` real de la entidad.*
- [x] 4.6 Corrección de redacción en `leerArchivoImportacion` (`FORM_SCRIPTS.js`): con una sola fila con error el
      mensaje dice "las filas 5 no tienen una fecha o un importe válido". Usar singular ("la fila 5 no tiene…") con
      una fila y plural ("las filas 5, 8 no tienen…") con varias. Visto el 2026-12-01 en publicacion2 con
      `2_error_sin_fecha.xlsx`; la validación en sí funciona (no importa nada). Compilar y releer en frío.
- [x] 4.7 Eliminar el botón "Exportar" de la solapa de cuotas (`CONTROL_FORM_111749861`, BUTTON) con
      `eliminar_control`: quedó reemplazado por "Exportar cartera" (ver proposal, decisión del 2026-12-01). Antes,
      confirmar que ningún otro evento lo referencia (`CONTROL_FORM_111749861`); su evento click queda huérfano y no
      hay tool para borrarlo. No tocar `btnExportar` (solapa "No encontrados"). Compilar, releer `form.html` en frío
      y verificar que el `TOTAL_MONTO` contiguo sigue en su lugar.
      *2026-12-01: eliminado (versión `ACTIVO 0`, COD_MODIFICACION 207). El evento click queda huérfano en la base.*

## 5. Testing automatizado (Playwright)

- [x] 5.1 `facturacion_convenio_fact_individual` ya está en `playwright/formularios.json`: lo cubre el smoke
      genérico, sin spec nuevo. Correr `npm test -- -g "facturacion_convenio_fact_individual"` (toolchain aparte,
      ver `playwright/README.md`) y confirmar que da verde. Es solo smoke, no valida el circuito.

## 6. Verificación manual

- [x] 6.1 Ubicación visual de "Ver cuotas" y "Exportar cartera" junto a los radios, a ancho de escritorio y en
      móvil. Requiere confirmación del desarrollador, con captura (`capturar_vista_previa_formulario`) o descripción
      de lo visto.
      *2026-12-01, publicacion2: ubicación confirmada por el desarrollador.*

## 7. Circuito guiado (agregado 2026-12-01)

- [x] 7.1 Reordenar los campos de `DIV_FECHAS` con `mover_control` (design D7): Desde 2, Hasta 3, Desde ant. 4,
      Hasta ant. 5 (`FECHA_DESDE` 11116199, `FECHA_HASTA` 11116200, `FECHA_DESDE_ANT` 11116201, `FECHA_HASTA_ANT`
      11116205). Ojo: `mover_control` deja el control antes del indicado. Compilar y verificar en `form.html` el orden
      Desde, Hasta, Desde ant., Hasta ant.
      *2026-12-01: hizo falta pasar `nuevoContenedorPadreId` (11116264); sin él, la tool respondió OK sin cambiar el
      `ORDEN`. Verificado en BD y en `form.html`.*
- [x] 7.2 `FORM_SCRIPTS.js`: funciones `prepararTablas()` y `tildarCuotas()` (design D8), asincrónicas y encadenadas,
      con `GIFCARGANDO` visible de principio a fin y oculto ante cualquier error; mensajes de fin de paso; corrección
      de `$("#memoObservaciones")`; en Tildar, marcar `LISTAR_TODOS`.
- [x] 7.3 `BTN_PREPARAR_TABLAS_CLICK` y `BTN_TILDAR_CUOTAS_CLICK`: llamar a las funciones de 7.2 y dejar el código
      anterior comentado con fecha y tarea. Escribir el archivo completo, compilar y releer en frío contra lo esperado.
- [x] 7.4 Verificación funcional (desarrollador, en publicacion2): las fechas se ven agrupadas; Preparar y Tildar muestran
      la pantalla de carga y su mensaje al terminar; Preparar con observaciones las deja en la solapa "Observaciones";
      Tildar deja cargadas las grillas y los totales igual que antes.
      *2026-12-01, publicacion2 (488329), criterio Certificado: spinner y mensajes de Preparar y Tildar confirmados
      por el desarrollador; en BD, 54 importadas y 54/54 tildadas con pago completo (igual que la ida y vuelta anterior).*

## 8. Actualizar: ubicación, validación y mensaje (agregado 2026-12-01)

- [x] 8.1 Mover `CON_CREDITOS` (111749828) y `BTN_ACTUALIZAR` (11116204) a `DIV_FECHAS` (11116264), en ese orden,
      después de `FECHA_HASTA_ANT` (design D9), pasando siempre `nuevoContenedorPadreId`. Verificar el `ORDEN` en
      `PROCESOS_SISTEMAS_CONTROLES` (versión más nueva), compilar y releer `form.html`.
      *2026-12-01: sin `nuevoControlAnteriorId` la tool los dejó al principio; se reordenó moviendo cada campo antes de
      Actualizar. Orden final: Zona, Desde, Hasta, Desde ant., Hasta ant., Con créditos, Actualizar.*
- [x] 8.2 `BTN_ACTUALIZAR_CLICK`: exigir Fecha desde y Fecha hasta; mensaje que indique qué falta. Código anterior
      comentado.
      *2026-12-01: solo Desde/Hasta obligatorias (`validarFechasActualizar`). El período anterior queda opcional por
      decisión del desarrollador: `FORM_ONLOAD` con `PRJ_TEPIC` precarga "Fecha desde ant." sin "Fecha hasta ant.".*
- [x] 8.3 `LlenarGrilla` (`FORM_SCRIPTS.js`): mensaje con cantidad y total, o aviso de cartera vacía con los botones
      de cartera deshabilitados. Compilar y releer en frío.
- [x] 8.4 Verificación funcional (desarrollador, en publicacion2): ubicación de Actualizar; Actualizar sin Fecha hasta
      → mensaje y no genera; Bomberos 01/03/2025–30/11/2026 → "54 cuotas por $279.403,00"; un período sin cuotas →
      aviso y botones deshabilitados.
      *2026-12-01: OK, confirmado por el desarrollador. En la base, la corrida 488330 generó 54 cuotas por $279.403
      (entidad 279).*
