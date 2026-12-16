## 1. Base de datos (DESARROLLO)

- [ ] 1.1 Extraer el DDL vigente de `PROC_TRAER_ASIENTOS_PERSONAL` (`extract_ddl`, envuelto en `SET TERM`) a `db-scripts/administrador_asientos_personal/rollback/03-proc-traer-asientos-personal-rollback.sql`
- [ ] 1.2 Extraer el DDL vigente de `PROC_GEN_ASIENTOPERSONAL_MASIVO` a `db-scripts/administrador_asientos_personal/rollback/04-proc-gen-asientopersonal-masivo-rollback.sql`
- [ ] 1.3 Extraer el DDL vigente de `PROC_BORRAR_ASIENTOS_PERSONAL` a `db-scripts/administrador_asientos_personal/rollback/05-proc-borrar-asientos-personal-rollback.sql`
- [ ] 1.4 Crear `PROC_GET_ANIOS_PERIODOS_LIQ`: `db-scripts/administrador_asientos_personal/pendientes/01-proc-get-anios-periodos-liq.sql`
- [ ] 1.5 Crear `PROC_GET_PERIODOS_LIQ_X_TIPO`: `db-scripts/administrador_asientos_personal/pendientes/02-proc-get-periodos-liq-x-tipo.sql`
- [ ] 1.6 Modificar `PROC_TRAER_ASIENTOS_PERSONAL` (filtros y asiento modelo): `db-scripts/administrador_asientos_personal/pendientes/03-proc-traer-asientos-personal.sql`
- [ ] 1.7 Modificar `PROC_GEN_ASIENTOPERSONAL_MASIVO` (saltear con asiento, modelo del período o combo, período cerrado, contrato `RESULTADO`/`MENSAJE_ERROR`): `db-scripts/administrador_asientos_personal/pendientes/04-proc-gen-asientopersonal-masivo.sql`
- [ ] 1.8 Modificar `PROC_BORRAR_ASIENTOS_PERSONAL` (no borrar contabilizados, período cerrado, contrato): `db-scripts/administrador_asientos_personal/pendientes/05-proc-borrar-asientos-personal.sql`

## 2. Formulario y dependencias

- [ ] 2.1 Crear el formulario común `abm/administrador_asientos_personal` en el módulo Personal con `jkmate-form-catalogo` (con ok), plantilla 1, y verificar que queda montado en `JK3-ADA/Forms/`
- [ ] 2.2 Crear y linkear con `crear_webservice_desde_procedure` los webservices `PROC_TRAER_ASIENTOS_PERSONAL`, `PROC_GEN_ASIENTOPERSONAL_MASIVO` y `PROC_BORRAR_ASIENTOS_PERSONAL`; verificar sus parámetros en `PARAMS_METODOS_WEBSERV`
- [ ] 2.3 Linkear los webservices existentes `PROC_GET_PERIODO_LIQUI_X_COD` y `PROC_LLENAR_TABLA_TEMP_FILTRO` y el reporte `reporteAsientoModulos`; revisar `dependencias/dependencias.json`

## 3. Controles

- [ ] 3.1 Panel "Filtrar liquidaciones" con `selTipoLiquidacion`, `selAnio`, `selPeriodo` (SELECT AJAX 17, datasets de design.md decisión 2), `txtMes`, `txtInicioPeriodo`, `txtFinPeriodo` (solo lectura), `selEmpresa`, `selAsientoModelo` y `btnActualizar`
- [ ] 3.2 Tres grupos de radios: `radioConAsiento`/`radioSinAsiento`/`radioAmbos`, `CON_CENTROS`/`SIN_CENTROS`/`AMBOS_CENTROS`, `CON_CUENTAS`/`SIN_CUENTAS`/`AMBAS_CUENTAS`
- [ ] 3.3 SELGRID `GRILLA_LIQUIDACIONES` con las columnas de design.md decisión 2 (total con `jk_Numero`)
- [ ] 3.4 Botones `btnGenerarAsiento`, `btnEliminarAsiento`, `btnImprimirAsiento`; `spinner`; modal `modalAsiento` con HTMLBOX `htmlAsiento` (iframe `abmFrame`)
- [ ] 3.5 `compilar_y_previsualizar` y verificar en `form.json`/`form.html` los IDs de 3.1 a 3.4 y el dataset dependiente de `selAnio`/`selPeriodo` (si no resuelve `@ID`, aplicar el fallback por webservice de design.md decisión 2)

## 4. Eventos

- [ ] 4.1 `FORM_SCRIPTS`: `cargarGrilla`, `abrirAsiento`, `generarAsientos`, `eliminarAsientos`, `imprimirAsientos`, `llenarFiltro` (sobre `PROC_LLENAR_TABLA_TEMP_FILTRO`) y `mostrarPeriodo`, con manejo de errores por `BSAlert`
- [ ] 4.2 `FORM_ONLOAD`: radios "Ambos" por defecto, `modoMultiseleccion` y `activarBuscador` en `GRILLA_LIQUIDACIONES`
- [ ] 4.3 `onSelectItem` de `selPeriodo` → `mostrarPeriodo`; `click` de `btnActualizar`, `btnGenerarAsiento`, `btnEliminarAsiento` y `btnImprimirAsiento` → su función (confirmar los tipos de evento en `skills/esquema-eventos.json`)
- [ ] 4.4 `ONPINTARCELDA` de `GRILLA_LIQUIDACIONES`: fechas DD/MM/YYYY con control de vacío; íconos ✓/✗ y ojo de ver asiento
- [ ] 4.5 `compilar_y_previsualizar` y releer en frío cada `.js` creado

## 5. Pruebas en DESARROLLO

- [ ] 5.1 Cargar `db-scripts/administrador_asientos_personal/datos-prueba/01-fixtures-asientos-personal.sql`
- [ ] 5.2 Cascada tipo → año → período y mes/inicio/fin (período 1073741828, Sueldo 2013)
- [ ] 5.3 Generar en 1073741828 con el modelo del período (900001): asientos balanceados, sin duplicar al regenerar una selección mixta
- [ ] 5.4 Generar en 1073741827 sin modelo y combo vacío (aviso); con 900002 en el combo: asientos guardados y marcados ✗ "Balanceado"
- [ ] 5.5 Filtros Con/Sin/Ambos asiento, centros y cuentas
- [ ] 5.6 Ver asiento en `modalAsiento`, corregirlo y verificar el cambio en la grilla
- [ ] 5.7 Imprimir asientos con `reporteAsientoModulos`
- [ ] 5.8 Eliminar no contabilizados y verificar que vuelven a figurar sin asiento. El rechazo de contabilizados se prueba solo si se puede contabilizar uno de prueba desde Contabilidad; no se fuerza `COD_ASIENTO_CONTABLE` por SQL
- [ ] 5.9 Cargar `datos-prueba/02-periodo-cerrado-prueba.sql` y verificar que generar y eliminar en 1073741827 se rechazan con el mensaje de período cerrado
- [ ] 5.10 Correr `datos-prueba/99-limpieza-fixtures-asientos-personal.sql` y verificar que los dos períodos y los asientos modelo vuelven al estado previo
