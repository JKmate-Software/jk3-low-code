# Tasks

## 1. Preparación

- [x] 1.1 Leer `JK3-ADA/Forms/1111210210-EmisionChequera/AGENTS.md` y confirmar con `buscar_formulario_vcs` que `abm/EmisionChequera` sigue tomado por el desarrollador en esta instancia (si no, ofrecer `jkmate-form-checkout`).
- [x] 1.2 Verificar que los respaldos en `db-scripts/EmisionChequera/rollback/` (`03-proc-existe-precompilador2-rollback.sql`, `04-proc-gencupones-emitirfecha-rollback.sql`) coinciden con la versión vigente en DESARROLLO: `HASH(RDB$PROCEDURE_SOURCE)` igual a 521463592701310000 y 551815146727839800 (relevados el 2026-12-02). Si alguno cambió, regenerar su rollback antes de seguir.

## 2. BD: emisión de DESARROLLO igual a Zunda

Se aplican con `jkmate-apply` (un ok del desarrollador para todo el grupo de `pendientes/`, destino DESARROLLO, en este orden).

- [x] 2.1 Crear `EMITIR_COMP_FECHAS_CONF_FDD_FHH` con `db-scripts/EmisionChequera/pendientes/01-emitir-comp-fechas-conf-fdd-fhh.sql`. Verificar que existe en `RDB$PROCEDURES` con `RDB$VALID_BLR = 1`.
- [x] 2.2 Crear `A_EMITIR_COMPROBANTES_FECH_GRUP` con `pendientes/02-a-emitir-comprobantes-fech-grup.sql`. Verificar igual que 2.1.
- [x] 2.3 Modificar `PROC_EXISTE_PRECOMPILADOR2` con `pendientes/03-proc-existe-precompilador2.sql`. Verificar que `SELECT EXISTE FROM PROC_EXISTE_PRECOMPILADOR2('PRJ_PLENITUD')` devuelve 1 y con `'PRJ_ZUNDA'` devuelve 0, sin error de conversión.
- [x] 2.4 Modificar `PROC_GENCUPONES_EMITIRFECHA` con `pendientes/04-proc-gencupones-emitirfecha.sql`. Verificar `RDB$VALID_BLR = 1` y que el fuente tiene la rama `A_EMITIR_COMPROBANTES_FECH_GRUP` y el texto "Falta Seleccionar el Tipo de comprobante".

## 3. BD: SPs nuevos de vencimientos

Mismo grupo de scripts que la sección 2 (mismo ok en `jkmate-apply`).

- [x] 3.1 Crear `PROC_INS_SEMI_FILTRO_COMP_VENC` con `pendientes/05-proc-ins-semi-filtro-comp-venc.sql`. Verificar por `firebird-desarrollo` solo con casos inválidos (no graban nada): `P_FILAS` vacío -> `RESULTADO 0` "Debe cargar al menos un vencimiento..."; `'2027-01-10;0;Importe;5;Porcentaje|2027-01-05;0;Importe;0;Importe'` -> `RESULTADO 0` con el mensaje de fechas crecientes (N° 2); `';0;Importe;0;Importe'` -> "no tiene fecha"; `'2027-01-10;0;Importe;150;Porcentaje'` -> "mayor al 100 %". El caso válido (graba el lote) se prueba desde el formulario en 6.1.
- [x] 3.2 Crear `PROC_DEL_SEMI_FILTRO_COMP_VENC` con `pendientes/06-proc-del-semi-filtro-comp-venc.sql`. Verificar que existe con `RDB$VALID_BLR = 1` y que con `P_GENERADOR` NULL devuelve `RESULTADO 0` (el borrado real se comprueba en 6.1).
- [x] 3.3 Crear `PROC_GET_TIPOS_MONTO` con `pendientes/07-proc-get-tipos-monto.sql`. Verificar que devuelve `Importe` y `Porcentaje`, en ese orden.
- [x] 3.4 Crear los webservices con `crear_webservice_desde_procedure` (`PROC_INS_SEMI_FILTRO_COMP_VENC`, `PROC_DEL_SEMI_FILTRO_COMP_VENC`) linkeados a `abm/EmisionChequera`. Verificar los parámetros registrados (`consultar_parametros_webservice`: `P_GENERADOR`, `P_FILAS` y su `TIPO`) y que quedan en `dependencias/dependencias.json`.

## 4. Formulario: grilla de vencimientos editable

- [x] 4.1 Con `modificar_columna_grilla` sobre `grillaVencimientos` (111121317): `FECHA_HASTA` -> `COD_TIPO_CONTROL` 18, `EDITABLE` 1, título "Fecha"; `PUNITORIO` y `DESCUENTO` -> tipo 1, `EDITABLE` 1, `CLASE` `jk_Numero`, títulos "Punitorio" y "Descuento"; `TIPO_MONTO_PUNITORIO` y `TIPO_MONTO_DESCUENTO` -> tipo 17, `EDITABLE` 1, títulos "Tipo punitorio" y "Tipo descuento", con `DATASET` a `PROC_GET_TIPOS_MONTO`, `CAMPO_CLAVE_DATASET` `TIPO_MONTO`, `CAMPO_DESC_DATASET` `DESCRIPCION` y `CAMPO_FILTRO` `A` en la misma llamada; `GENERADOR` y `ORDEN` -> `OCULTA` 1.
- [x] 4.2 Con `agregar_columna_grilla`, columna `ELIMINAR` (tipo 1, no editable, sin título, primera posición) para el ícono de borrar fila, como `INDUMENTARIAS` en `1000110356-indumentaria`.
- [x] 4.3 Con `crear_control`, botón "Agregar vencimiento" dentro de `tab_Vencimiento` (111121314), antes de `grillaVencimientos`, con `RESPONSIVE` `col-md-3`. Consultar antes en la BD (incluidos inactivos) que no exista ya un botón equivalente.
- [x] 4.4 `compilar_y_previsualizar` hasta `exitoso: true` y releer en frío `form.json`/`form.html` buscando `111121317` y el ID del botón nuevo: columnas con los valores de 4.1 y 4.2, botón dentro del tab.

## 5. Formulario: eventos

- [x] 5.1 En `eventos/1111210210-FORM_SCRIPTS.js` (código completo, releído en frío contra el original), agregar `agregarVencimiento()` (agrega una fila con `FuncionesGrillas.agregarFilaInline('grillaVencimientos', fila, false, true)`, tipos en `Importe`, ícono de eliminar en `ELIMINAR`) y `eliminarVencimiento(event)` (con `eliminarFilaInline`). Verificar en el preview que agrega y borra filas.
- [x] 5.2 Agregar `armarFilasVencimientos()`: recorre todas las filas de `grillaVencimientos` (no las seleccionadas) y arma el texto de `P_FILAS` del design (D4), con la fecha en `AAAA-MM-DD` (`moment`) y los montos con punto. Verificar en el preview que una fila recién editada, sin guardar, llega con sus valores; si `FuncionesGrillas.data(id).filas` no los trae, leer con `FuncionesGrillas.controles(id).porFila(i)`.
- [x] 5.3 Modificar `generarCupones()`: después de `validar()`, si la grilla está vacía mostrar "Debe cargar al menos un vencimiento en la solapa Vencimientos." y salir; si no, llamar a `PROC_INS_SEMI_FILTRO_COMP_VENC` (`WebserviceJKMT.Ejecutar`, `asincrono` false), mostrar `MENSAJE_ERROR` con `BSAlert` si `RESULTADO != 1` o el error del callback, y no emitir; con éxito, pasar el `GENERADOR` a `getrowNoGenera()` como `FILTRO_TABLA_VENC` (en lugar de `generarFiltro("grillaVencimientos", "GENERADOR")`), emitir y después llamar siempre a `PROC_DEL_SEMI_FILTRO_COMP_VENC`, avisando con `BSAlert` si falla. `generarFiltro()` queda igual.
- [x] 5.4 Con `crear_evento_control`, evento `click` del botón de 4.3 que llama a `agregarVencimiento()` (confirmar antes en `skills/esquema-eventos.json` que `click` aplica al tipo BUTTON).
- [x] 5.5 Dejar visible `tab_Vencimiento`: la línea 7 de `FORM_SCRIPTS.js` (`$("#TAB_tab_Vencimiento").hide();`) queda comentada; reemplazar la nota "FLEHMANN DESCOMENTA ESTA LINEA" por un comentario con fecha que diga que el tab se muestra desde este change.
- [x] 5.6 `compilar_y_previsualizar` hasta `exitoso: true` y releer en frío `form.html` buscando `agregarVencimiento`, `armarFilasVencimientos` y `PROC_INS_SEMI_FILTRO_COMP_VENC`.

## 6. Integración

- [x] 6.1 Testing con Claude in Chrome contra PLENITEST (telemedicina.jakemate.net:15200): abrir Emisión de Chequera JK3, solapa Vencimientos; emitir sin vencimientos (mensaje de obligatorio, no emite); cargar un vencimiento sin fecha y otro con fechas decrecientes (mensajes de la spec); cargar dos vencimientos válidos y emitir para un cliente de prueba que indique el desarrollador (la emisión genera precomprobantes en DESARROLLO: pedir su ok antes). Verificar por `firebird-desarrollo` que cada `COD_PREIMPRESION` nuevo tiene dos filas en `PRE_VENCIMIENTOS_COMPROBANTES` con `ORDEN` 1 y 2 y montos según el tipo, y que el lote ya no está en `SEMI_FILTRO_COMPROBANTES_VENC`. Registrar qué se ejercitó.
  - Ejercitado 2026-12-02: alta y baja de filas; P_FILAS con fecha AAAA-MM-DD, `150,5` -> `150.5` y tipos `Importe`/`Porcentaje`; mensajes de grilla vacia, "N° 2 no tiene fecha" y fechas crecientes sin llamar a la emision; lote 1 descartado aunque la emision fallara (bloqueada a proposito en la prueba). Emision real: cliente 5273205 (config 466458, cuota 106 de 15700), talonario/tipo 53 forzados en la pagina porque el usuario JAKEMATE no tiene tipos de comprobante por perfil -> COD_PREIMPRESION 270900 con ORDEN 1 (20/12/2026, descuento 10 % = 1570) y ORDEN 2 (10/01/2027, recargo 500); lote 2 borrado de SEMI_FILTRO_COMPROBANTES_VENC.
- [x] 6.2 Verificar que `abm/emisiondechequeras` (1000010136) no se ve afectado: en el fuente aplicado de `PROC_GENCUPONES_EMITIRFECHA` no hay ninguna condición que devuelva `SALIDA = 0` por `FILTRO_TABLA_VENC` nulo, y la firma es igual a la del rollback. Emitir desde ese formulario genera precomprobantes reales: solo si el desarrollador lo pide.
- [x] 6.3 Testing automatizado (Playwright): `abm/EmisionChequera` ya está en `playwright/formularios.json`, el smoke genérico lo cubre (sin spec nuevo). Correr `npm test -- -g "EmisionChequera"` con el toolchain externo (nunca `npm install` en el repo) y verificar que pasa.
  - 2026-12-02: el smoke fallaba por `table.dataTable` #3 sin `thead` (clon de pie de DataTables de `Grilla_Categoria`); corregido en `playwright/helpers/smoke.js` (`verificarGrillas` ignora `.dataTables_scrollHead`/`.dataTables_scrollFoot`). Sigue fallando por errores de consola previos, ajenos al change: `resizeIframe is not defined` (plataforma) y `CargarDdl` con datos null desde `CHKCOBRADOR_CHANGE`. El desarrollador la da por cubierta: esos dos errores quedan para otra tarea.
- [x] 6.4 Verificación en producción de Zunda (no tiene base de testing; solo lo que no se puede en DESARROLLO): después del pase (qué pasar: `design.md`, Migration Plan, paso 3), emitir para un solo cliente con dos vencimientos por la rama `PRJ_ZUNDA`. Confirmar las filas en `PRE_VENCIMIENTOS_COMPROBANTES` y que el lote se borró de `SEMI_FILTRO_COMPROBANTES_VENC`. Es una emisión real: usar un cliente y período al que igual le correspondía emitir. Requiere confirmación del desarrollador (captura o descripción de lo visto).
  - 2026-12-02, copia local de producción de Zunda (`firebird-zunda`, `ZUNDA_or.fdb`), a pedido del desarrollador y fuera del flujo de `db-scripts/`: se crearon los SPs 05, 06 y 07 y se probó la rama `PRJ_ZUNDA` por SQL. `PROC_EXISTE_PRECOMPILADOR2('PRJ_ZUNDA')` = 1. Lote 1: 10/01/2027 con 10 % de descuento y 31/01/2027 con 500 de punitorio. `PROC_GENCUPONES_EMITIRFECHA` para el cliente 2381 (configuración 41519, talonario 10679, tipo 10766, período 2) devolvió SALIDA 1. Resultado: COD_PREIMPRESION 4797 (cuota 7, total 39567) con ORDEN 1 DESCUENTO 3956.7 y ORDEN 2 RECARGO 500 en `PRE_VENCIMIENTOS_COMPROBANTES`. El lote se descartó con `PROC_DEL_SEMI_FILTRO_COMP_VENC`. `NRO_COMPROBANTE` queda vacío hasta la impresión, como en el resto de la emisión. El desarrollador da por verificada la rama con esta prueba (el formulario ya se probó en DESARROLLO con el mismo JS).

## Workflow follow-up

- Tarea 7087: su descripción todavía dice DATAGRID y "si no hay vencimientos, la emisión se comporta igual que hoy". El 2026-12-02 se le agregó un comentario con el alcance real, sin editar la descripción.
- Archivar con `jkmate-archive`: sync de la spec, migración de los SPs a ClienteFlutterMigraciones y comentario de cierre en la tarea.
- Rollback, si hiciera falta: primero `04-proc-gencupones-emitirfecha-rollback.sql`, después `03-...` (la versión nueva de `PROC_GENCUPONES_EMITIRFECHA` depende de `A_EMITIR_COMPROBANTES_FECH_GRUP`), y los `DROP` de los encabezados de los scripts nuevos.
