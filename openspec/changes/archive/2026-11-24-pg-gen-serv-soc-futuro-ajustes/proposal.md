**Tarea JKmate:** #6878 -- Generación Servicios Sociales (Futuro): importe editable, registro de modificaciones, totales automáticos y fecha de habilitación manual

## Why

Futuro pidió siete ajustes en Generación de Servicios Sociales (`111161007`). Hoy el importe de un integrante solo se edita con "Precio fijo" tildado. Tampoco queda constancia de quién modificó una afiliación. Debajo de Afiliación se ven códigos internos, y los totales solo se refrescan con el botón Actualizar. Además, la fecha de habilitación cargada a mano se pierde al generar el certificado. Por último, DESARROLLO está atrasado respecto de futuro-prod en el circuito de cuotas periódicas, así que hoy no se puede probar ningún cambio sobre ese circuito.

## What Changes

- **Sincronizar DESARROLLO con futuro-prod**, como paso previo:
  - Columna `CONFIG_CUOTAS_PER_TEMP.COD_USUARIO_LOGUEADO`.
  - SPs `PROC_SET_US_LOG_CONFCUOPER_TEMP` (nuevo en DESARROLLO, con su webservice), `PROC_UPDATE_CONFIG_CUO_PER_CLI` (pasa de 14 a 19 parámetros), `JKMT_EVAL_CONFIG` (descuento por integrante `VALDESCSS`/`TIPODESCSS`) y `PROC_GET_CONFIG_CUOTA_PER_CLI` (suma `TIPO_DESCUENTO`, `DESCUENTO`, `MOTIVO_SALIDA`, `EDAD`).
- **Importe siempre editable (PRJ_FUTURO)**: `txtImporte` queda habilitado aunque "Precio fijo" no esté tildado, y el check no se tilda solo. Si el usuario no tilda Precio fijo, el cálculo del plan sigue pisando el importe, sin aviso (decisión del cliente).
- **Registro automático de modificaciones (PRJ_FUTURO)**: cuando Generar Certificado termina bien sobre una afiliación existente, se graba sin intervención del usuario un mensaje en `MENSAJES_CLIENTES`:
  - categoría SISTEMA (`COD_CATEGORIA_MENSAJE = 0`);
  - usuario logueado y `COD_CONFIGURACION`;
  - texto indicando que se modificó la afiliación y quién lo hizo.

  Se graba con el webservice existente `PROC_AGREGAR_MENSAJE_JK3_FUT`. No se pide Causa ni N° Pedido: el panel de Plenitud sigue siendo solo de Plenitud.
- **Ocultar códigos internos (PRJ_FUTURO)**: se oculta el HTMLBOX `CONTROL_FORM_111121513`, que tiene `txtCodConfiguracion`, `txtCodDomicilio`, `txtCodListaPrecio` y otros. No se borra porque el JS lo usa.
- **Botones arriba de la grilla (todos los clientes)**: borrar (`CONTROL_FORM_111122476`), editar (`CONTROL_FORM_111122477`) y agregar (`CONTROL_FORM_111121730`) quedan antes de `GRILLAINTEGRANTES`.
- **Totales automáticos (PRJ_FUTURO)**: después de aceptar un integrante (alta o edición) o de borrarlo, se recalculan Total, Descuentos aplicados y Total con descuentos, sin presionar Actualizar. Las alertas de validación del plan se siguen mostrando.
- **Fecha de habilitación manual (todos los clientes)**:
  - Nueva columna `CONFIG_CUOTA_PER_CLI_TEMP.FECHA_HAB_MANUAL` y nuevo SP `PROC_SET_FECHA_HAB_MANUAL_TEMP` (con su webservice).
  - El formulario marca la fila cuando el usuario cambia la fecha de habilitación en el modal del integrante.
  - Con la marca, `PROC_GUARDAR_TMP_CONF_TEMP` deja de recalcular esa fecha.

## Capabilities

### New Capabilities
- `generacion_servicios_sociales/edicion-integrantes-afiliacion`: edición del importe y de la fecha de habilitación de cada integrante, posición de los botones de la grilla y recálculo automático de totales.
- `generacion_servicios_sociales/datos-internos-afiliacion-ocultos`: ocultar a Futuro los códigos internos de la afiliación.

### Modified Capabilities
- `generacion_servicios_sociales/registro-modificaciones-afiliacion`: se suma el registro automático en `MENSAJES_CLIENTES` para Futuro (requisito nuevo). Los requisitos de Plenitud no cambian.

## Impact

**Formularios / código afectado**
- `JK3-ADA/Forms/111161007-generacion_servicios_sociales/`:
  - `eventos/111161007-FORM_SCRIPTS.js`: `CargarDatosSistemaActual`, `EditarFilaAfiliado`, `LimpiarModalAdd`, `AgregarIntegrante`, `BorrarConfigCliente` y `GenerarCertificado`, más funciones nuevas para el registro Futuro y la marca de fecha manual.
  - `eventos/111161007-FORM_ONLOAD.js`.
  - `eventos/111161007-111121729-CHKPRECIOFIJO_CHANGE.js`.

**Tools MCP para el cambio estructural**
- `mover_control` (3 botones), `crear_webservice_desde_procedure` (`PROC_SET_US_LOG_CONFCUOPER_TEMP`, `PROC_SET_FECHA_HAB_MANUAL_TEMP`), `linkear_webservice_formulario` (`PROC_AGREGAR_MENSAJE_JK3_FUT`, si no está linkeado) y `compilar_y_previsualizar`. Los eventos existentes se editan en su `.js`.

**Base de datos** (scripts en `db-scripts/generacion_servicios_sociales/pendientes/`, se aplican con confirmación explícita vía `jkmate-apply`, solo en DESARROLLO)
- Nuevos:
  - columnas `CONFIG_CUOTAS_PER_TEMP.COD_USUARIO_LOGUEADO` y `CONFIG_CUOTA_PER_CLI_TEMP.FECHA_HAB_MANUAL`;
  - SPs `PROC_SET_US_LOG_CONFCUOPER_TEMP` (copia de futuro-prod) y `PROC_SET_FECHA_HAB_MANUAL_TEMP`.
- Modificados, con rollback previo en `rollback/`:
  - `PROC_UPDATE_CONFIG_CUO_PER_CLI`, `JKMT_EVAL_CONFIG` y `PROC_GET_CONFIG_CUOTA_PER_CLI` (versión de futuro-prod);
  - `PROC_GUARDAR_TMP_CONF_TEMP` (respeta `FECHA_HAB_MANUAL`).

**Consumidores de objetos modificados (`JKMT_DONDE_SE_USA`)**

| Objeto modificado | Cambio | Consumidores | Riesgo |
|---|---|---|---|
| `PROC_UPDATE_CONFIG_CUO_PER_CLI` | Agrega 5 parámetros de entrada | Solo `abm/generacion_servicios_sociales`. Su webservice ya manda los 19, así que el cambio lo arregla. | **ALTO** (por tipo de cambio) |
| `JKMT_EVAL_CONFIG` | Lógica interna, misma firma: aplica el descuento por integrante igual que en prod | `abm/generacion_servicios_sociales`; `abm/crm_cotizar_ss`, `abm/crm_paso2` y `abm/modificarcontratos` vía `jkmtEvalConfig`; el SP `PROC_COTIZAR_PRODUCTO_NUEVOVSS` | MEDIO |
| `PROC_GUARDAR_TMP_CONF_TEMP` | Lógica interna, misma firma | Lo llama `PROC_GRABA_TMPVARSERVSOCCC`, que usan `JKMT_EVAL_CONFIG` y `JKMT_EVAL_CONFIG_AGREGADO`. Llega a los formularios de la fila anterior y a `abm/modificarcontratos` (`jkmtEvalConfigAgregado`). Como esos formularios no marcan `FECHA_HAB_MANUAL`, no cambian de comportamiento. | MEDIO |
| `PROC_GET_CONFIG_CUOTA_PER_CLI` | Agrega 4 campos de resultado | `abm/generacion_servicios_sociales` y, vía `ws_crm_listar_beneficiarios_plan_`, los formularios `abm/crm_*` (adjuntar_archivos_ss, declaracion_de_salud, descuentos, paso2 a paso6), `abm/sf_*` (adjuntar_archivos, paso2, paso3, paso5, paso6), `abm/vss_paso3` a `vss_paso5` y `abm/modificarcontratos` | BAJO |

**Dependencias nuevas a declarar en `dependencias.json`** (111161007)
- Webservices `PROC_SET_US_LOG_CONFCUOPER_TEMP`, `PROC_SET_FECHA_HAB_MANUAL_TEMP` y `PROC_AGREGAR_MENSAJE_JK3_FUT`.

**Riesgos**
- Si los totales se recalculan después de cada alta o baja de integrante, el mismo BSAlert de validación aparece más veces. El cliente lo aceptó.
- El registro del mensaje es una llamada aparte, posterior al guardado. Si falla, la afiliación queda guardada sin mensaje y se avisa al usuario.
- No se consultaron las migraciones pendientes: falta `CF_MIGRACIONES_EXE` en `.env`.
