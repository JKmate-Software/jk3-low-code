## 1. Base de datos (DESARROLLO)

- [x] 1.1 Extraer el DDL vigente de `PROC_TRAER_ASIENTOS_PERSONAL` (`extract_ddl`, envuelto en `SET TERM`) a `db-scripts/administrador_asientos_personal/rollback/03-proc-traer-asientos-personal-rollback.sql`
- [x] 1.2 Extraer el DDL vigente de `PROC_GEN_ASIENTOPERSONAL_MASIVO` a `db-scripts/administrador_asientos_personal/rollback/04-proc-gen-asientopersonal-masivo-rollback.sql`
- [x] 1.3 Extraer el DDL vigente de `PROC_BORRAR_ASIENTOS_PERSONAL` a `db-scripts/administrador_asientos_personal/rollback/05-proc-borrar-asientos-personal-rollback.sql`
- [x] 1.4 Crear `PROC_GET_ANIOS_PERIODOS_LIQ`: `db-scripts/administrador_asientos_personal/pendientes/01-proc-get-anios-periodos-liq.sql`
- [x] 1.5 Crear `PROC_GET_PERIODOS_LIQ_X_TIPO`: `db-scripts/administrador_asientos_personal/pendientes/02-proc-get-periodos-liq-x-tipo.sql`
- [x] 1.6 Modificar `PROC_TRAER_ASIENTOS_PERSONAL` (filtros y asiento modelo): `db-scripts/administrador_asientos_personal/pendientes/03-proc-traer-asientos-personal.sql`
- [x] 1.7 Modificar `PROC_GEN_ASIENTOPERSONAL_MASIVO` (saltear con asiento, modelo del período o combo, período cerrado, contrato `RESULTADO`/`MENSAJE_ERROR`): `db-scripts/administrador_asientos_personal/pendientes/04-proc-gen-asientopersonal-masivo.sql`
- [x] 1.8 Modificar `PROC_BORRAR_ASIENTOS_PERSONAL` (no borrar contabilizados, período cerrado, contrato): `db-scripts/administrador_asientos_personal/pendientes/05-proc-borrar-asientos-personal.sql`
- [x] 1.9 Corregir en `PROC_TRAER_ASIENTOS_PERSONAL` TOTAL, FECHA_CONTABLE, NRO_COMPROBANTE y DEPARTAMENTO de las filas con asiento (hallado en 5.5): `db-scripts/administrador_asientos_personal/pendientes/06-proc-traer-asientos-personal-datos-liq.sql`, respaldo en `rollback/06-...-rollback.sql`

## 2. Formulario y dependencias

- [x] 2.1 Crear el formulario común `abm/administrador_asientos_personal` en el módulo Personal con `jkmate-form-catalogo` (con ok), plantilla 1, y verificar que queda montado en `JK3-ADA/Forms/`
- [x] 2.2 Crear y linkear con `crear_webservice_desde_procedure` los webservices `PROC_TRAER_ASIENTOS_PERSONAL`, `PROC_GEN_ASIENTOPERSONAL_MASIVO` y `PROC_BORRAR_ASIENTOS_PERSONAL`; verificar sus parámetros en `PARAMS_METODOS_WEBSERV`
- [x] 2.3 Linkear los webservices existentes `PROC_GET_PERIODO_LIQUI_X_COD` y `PROC_LLENAR_TABLA_TEMP_FILTRO` y el reporte `reporteAsientoModulos`; revisar `dependencias/dependencias.json`

## 3. Controles

- [x] 3.1 Panel "Filtrar liquidaciones" con `selTipoLiquidacion`, `selAnio`, `selPeriodo` (SELECT AJAX 17, datasets de design.md decisión 2), `txtMes`, `txtInicioPeriodo`, `txtFinPeriodo` (solo lectura), `selEmpresa`, `selAsientoModelo` y `btnActualizar`
- [x] 3.2 Tres grupos de radios: `radioConAsiento`/`radioSinAsiento`/`radioAmbos`, `CON_CENTROS`/`SIN_CENTROS`/`AMBOS_CENTROS`, `CON_CUENTAS`/`SIN_CUENTAS`/`AMBAS_CUENTAS`
- [x] 3.3 SELGRID `GRILLA_LIQUIDACIONES` con las columnas de design.md decisión 2 (total con `jk_Numero`)
- [x] 3.4 Botones `btnGenerarAsiento`, `btnEliminarAsiento`, `btnImprimirAsiento`; `spinner`; modal `modalAsiento` con HTMLBOX `htmlAsiento` (iframe `abmFrame`)
- [x] 3.5 `compilar_y_previsualizar` y verificar en `form.json`/`form.html` los IDs de 3.1 a 3.4 y el dataset dependiente de `selAnio`/`selPeriodo` (si no resuelve `@ID`, aplicar el fallback por webservice de design.md decisión 2)
- [x] 3.6 Restaurar `DATASET`, `CAMPO_CLAVE_DATASET` y `CAMPO_DESC_DATASET` junto con `CAMPO_FILTRO` en `selAnio` y `selPeriodo` (un `modificar_control` con solo `CAMPO_FILTRO` los había dejado en NULL) y verificar la última versión de cada control en `PROCESOS_SISTEMAS_CONTROLES`

## 4. Eventos

- [x] 4.1 `FORM_SCRIPTS` con la estructura de Ventas (design.md decisión 8): `abrirAsiento`, `generarAsientoXFila` -> `generarAsientosBD(codigo)`, `eliminarAsiento` -> `borrarAsientosBD(codigo)` e `imprimirAsiento`, con `PROC_LLENAR_TABLA_TEMP_FILTRO`, `function () {}` y `BSAlert` en cada error y `RESULTADO != 1`; más `mostrarPeriodo` (`PROC_GET_PERIODO_LIQUI_X_COD`)
- [x] 4.2 `FORM_ONLOAD` como Ventas: radios "Ambos" por defecto, `activarBuscador` y `modoMultiseleccion(1, ...)` en `GRILLA_LIQUIDACIONES`, `selAnio`/`selPeriodo` deshabilitados
- [x] 4.3 `BTNACTUALIZAR_CLICK` con la carga inline (params por radio, spinner, `for (let i in resultados)` con fechas `moment`, íconos ✓/✗ y `VER_ASIENTO`, `llenarGrilla` + `modoMultiseleccion`); clicks de Generar (`generarAsientoXFila();`), Eliminar (selección + `BSConfirm`) e Imprimir (selección); `onSelectItem` de `selTipoLiquidacion`/`selAnio` (cascada con `SelectJKMT().filtros`) y de `selPeriodo` (`mostrarPeriodo`)
- [x] 4.4 Dejar sin efecto `ONPINTARCELDA` de `GRILLA_LIQUIDACIONES` (no hay tool para borrar eventos: se guarda una versión que solo hace `return valor;`)
- [x] 4.5 `compilar_y_previsualizar` y releer en frío cada `.js`

## 5. Pruebas en DESARROLLO

- [x] 5.1 Cargar `db-scripts/administrador_asientos_personal/datos-prueba/01-fixtures-asientos-personal.sql`
- [x] 5.2 Cascada tipo → año → período y mes/inicio/fin (período 1073741828, Sueldo 2013)
- [x] 5.3 Generar en 1073741828 con el modelo del período (900001): asientos balanceados, sin duplicar al regenerar una selección mixta
- [x] 5.4 Generar en 1073741827 sin modelo y combo vacío (aviso); con 900002 en el combo: asientos guardados y marcados ✗ "Balanceado"
- [x] 5.5 Filtros Con/Sin/Ambos asiento, centros y cuentas
- [x] 5.6 (Cerrada 2026-12-17 por decisión del desarrollador: la corrección desde abm/asientos_modulos queda fuera de alcance) Ver asiento en `modalAsiento`, corregirlo y verificar el cambio en la grilla (2026-12-16: el ojo abre el asiento y al cerrar el modal la grilla se recarga; corrección simulada con datos-prueba/03 -> la fila pasó a Balanceado. Corregir desde abm/asientos_modulos NO funciona para asientos de Personal: su FORM_ONLOAD con ABMForm.estado=="2" hace $("#anulado").click() y deshabilita liquidación, y CK_ASIENTOS_MODULOS rechaza el guardado; form tomado por APELAEZ, fuera de este change)
- [x] 5.7 Imprimir asientos con `reporteAsientoModulos`
- [x] 5.8 Eliminar no contabilizados y verificar que vuelven a figurar sin asiento. El rechazo de contabilizados se prueba solo si se puede contabilizar uno de prueba desde Contabilidad; no se fuerza `COD_ASIENTO_CONTABLE` por SQL
- [x] 5.9 Cargar `datos-prueba/02-periodo-cerrado-prueba.sql` y verificar que generar y eliminar en 1073741827 se rechazan con el mensaje de período cerrado
- [x] 5.10 Correr `datos-prueba/99-limpieza-fixtures-asientos-personal.sql` y verificar que los dos períodos y los asientos modelo vuelven al estado previo
