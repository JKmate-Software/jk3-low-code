**Tarea JKmate:** #6182 -- Agregar columna "Nro documento" en tabla Planes principales - visualizacion_datos_contratos_ss2

## Why

En `abm/visualizacion_datos_contratos_ss2`, la tabla de planes principales muestra nombre, categoría, edad, plan e importe de cada integrante, pero no su documento. Sin ese dato, el operador no puede identificar a un integrante sin salir del formulario. Se pide mostrarlo con formato tipo + número (p.ej. `DNI 30123456`) para todos los clientes, incluido JDPAZ.

Además, la tabla de planes adicionales individuales muestra repetido el mismo plan de un integrante: `CONFIG_CLIENTE_SERV_ADIC_TEMP` tiene varias filas activas del mismo `(COD_CONFIGURACION, ORDEN, COD_PLAN_SERVICIO_SOCIAL)` con `ORDEN_DET_CFG` distintos (29 casos en DESARROLLO, casi todos del plan 46). Algunas son copias sin datos, pero otras son contrataciones reales con su propio beneficiario en `CONFIG_CUOTA_PER_BENEF_TEMP` (p.ej. 642731). Se pide ver una sola fila por integrante y plan, con el importe total, y poder consultar sus beneficiarios desde la tabla.

## What Changes

- Nueva columna **"Nro documento"** en la tabla `PLANES_PRINCIPALES`, ubicada entre "Plan" e "Importe", con y sin el precompilador `PRJ_COL_JDPAZ`.
- El SP `PROC_PLANES_CONTRATO_VENTASSTMP` suma, **al final** de su `RETURNS`, un campo de salida `NRO_DOCUMENTO VARCHAR(60)`. Se llena solo en el bloque de planes principales como `TIPO_DOCUMENTO || ' ' || NRO_DOCUMENTO` (sin tipo, solo el número) y queda en `NULL` en los bloques de adicionales. Es un cambio aditivo: no cambia parámetros de entrada ni campos existentes.
- El JS que arma las filas agrega la celda nueva y muestra vacío cuando el valor es nulo.
- `#tabla_planes_individuales` pasa a mostrar **una fila por integrante (`ORDEN`) y plan**, con el importe sumado de las filas que cuentan: la original (menor `ORDEN_DET_CFG`) más toda fila que tenga al menos un beneficiario. Las demás se descartan como copias. Lo resuelve un SP + webservice **nuevos, solo para este formulario**.
- Nueva columna "Beneficiarios" en esa tabla: si el integrante tiene beneficiarios en ese plan, un botón abre una modal con una grilla de nombre, documento, categoría y monto asegurado de todos ellos.
- Se **revierte** la deduplicación que se había aplicado en `PROC_PLANES_CONTRATO_VENTASSTMP` (bloque `ADICIONALES_IND`), porque ocultaba contrataciones reales y cambiaba los reportes. El SP vuelve a como estaba, conservando `NRO_DOCUMENTO`.
- **Fuera de alcance:** los reportes que consumen `PROC_PLANES_CONTRATO_VENTASSTMP` (quedan como estaban antes de la deduplicación); corregir `PROC_GET_BENEFICIARIOS` (no devuelve beneficiarios de planes adicionales porque su `SUSPEND` quedó dentro del `ELSE IF`, y cruza sin `ORDEN`), que queda como hallazgo aparte; y corregir el origen de las copias en `CONFIG_CLIENTE_SERV_ADIC_TEMP` (`PROC_INSERT_ADIC`, `PROC_SET_CONFIG_CLI_SERV_ADIC`, `PROC_INSERT_PRE_CONFIG*`, etc.).

## Capabilities

### New Capabilities
- `visualizacion_datos_contratos_ss2/planes-principales-nro-documento`: mostrar el documento de cada integrante en la tabla de planes principales del formulario y, en la tabla de adicionales individuales, una fila por integrante y plan con acceso a sus beneficiarios.

### Modified Capabilities
- (ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100841134-visualizacion_datos_contratos_ss2/` (`abm/visualizacion_datos_contratos_ss2`).
  - Control HTMLBOX `PLANES_PRINCIPALES` (`COD_PROCESO_SISTEMA_CONTROL` 100841693): `<th>` nuevo en su `TEXTO`.
  - Evento `FORM_SCRIPTS` (`eventos/100841134-FORM_SCRIPTS.js`), función `generarDatosContrato()`: ambas variantes de fila (JDPAZ y resto). También `generarDatosContratoJardines()`, que hoy no se llama, para mantener la coherencia.
  - Control HTMLBOX `PLANES_ADICIONALES_INDIVIDUALES` (`COD_PROCESO_SISTEMA_CONTROL` 100841695): `<th>` "Beneficiarios".
  - Controles nuevos: `MODAL` `MODAL_BENEFICIARIOS` y, adentro, `SELGRID` `GRD_BENEFICIARIOS` con 4 columnas.
  - `generarDatosContrato()` deja de llamar a `ws_crm_mostrar_planes_indiv_tmp` (el webservice sigue existiendo para los reportes) y pasa a usar el webservice nuevo. Función nueva `verBeneficiarios()`.
- **Tools MCP para el cambio estructural:** `modificar_control` (TEXTO de los HTMLBOX), `crear_control` (modal y grilla), `agregar_columna_grilla`, `crear_webservice_desde_procedure` (crea y linkea), `listar_webservices_del_formulario` y `compilar_y_previsualizar`. El JS del evento existente se edita directo en `eventos/`.
- **Cambios de BD** (sin cambios de esquema de tablas):
  - `PROC_PLANES_CONTRATO_VENTASSTMP`: campo de salida `NRO_DOCUMENTO` al final (aplicado: `aplicados/20260928-alter-proc-planes-contrato-ventasstmp-nro-documento.sql`). La deduplicación de `ADICIONALES_IND` (aplicada: `aplicados/20260928-alter-proc-planes-contrato-ventasstmp-dedup-adic-ind.sql`) se revierte con un script nuevo.
  - SPs nuevos: `PROC_LIST_ADIC_IND_CONTRATO_TMP` (adicionales individuales agrupados por integrante y plan, con `CANT_BENEFICIARIOS`) y `PROC_LIST_BENEF_ADIC_IND_TMP` (beneficiarios de un integrante y plan).
  - Scripts en `db-scripts/visualizacion_datos_contratos_ss2/pendientes/`.
- **Dependencias nuevas en `dependencias.json`:** los webservices `PROC_LIST_ADIC_IND_CONTRATO_TMP` y `PROC_LIST_BENEF_ADIC_IND_TMP` (se linkean al crearlos con `crear_webservice_desde_procedure`).
- **Consumidores del SP modificado** (`JKMT_DONDE_SE_USA('PROC_PLANES_CONTRATO_VENTASSTMP', NULL, NULL, NULL)`). Todos quedan en riesgo **BAJO**: el único cambio que les llega es el campo `NRO_DOCUMENTO` al final. La deduplicación de `ADICIONALES_IND`, que los subía a MEDIO, se revierte:
  - `abm/visualizacion_datos_contratos_ss2` / `FORM_SCRIPTS` (riesgo BAJO): vía `ws_crm_mostrat_planes_contrato_tmp`, `ws_crm_mostrar_planes_grupales_tmp` y `ws_crm_mostrar_planes_indiv_tmp`. Es el consumidor objetivo del cambio.
  - Webservice `ws_crm_mostrat_planes_contrato_tmp` (riesgo BAJO): reportes `crm_reporte_contrato_tmp`, `ReporteContratoTmp`, `crm_multicotiz_ss`.
  - Webservice `ws_crm_mostrar_planes_grupales_tmp` (riesgo BAJO): reportes `ReporteContratoJardinesTemp`, `ReporteContratoTmp`, `crm_multicotiz_ss`, `crm_reporte_contrato_tmp`.
  - Webservice `ws_crm_mostrar_planes_indiv_tmp` (riesgo BAJO): reportes `crm_reporte_contrato_tmp`, `ReporteContratoTmp`, `crm_multicotiz_ss`.
  - Webservice `getDatosPlanesPrincipales` (riesgo BAJO): reporte `reporte_crm_generico_config`.
  - Webservices `planesPrincipalesContratoVentasTMP`, `planesAdicGrupalContratoVentasTMP`, `planesAdicIndivContratoVentasTMP` (riesgo BAJO): reporte `ReporteContratoJardinesTemp`.
  - Entre la aplicación de la deduplicación y su reversión (2026-09-28), los consumidores de `ADICIONALES_IND` devolvieron una sola fila por integrante y plan. Con la reversión vuelven a su contenido original.
  - Todos usan `SELECT * FROM PROC_PLANES_CONTRATO_VENTASSTMP(...)` y los reportes leen los campos por nombre, así que el campo extra se ignora. Riesgo residual: algún consumidor que lea por posición (ver `design.md` -- Risks).
