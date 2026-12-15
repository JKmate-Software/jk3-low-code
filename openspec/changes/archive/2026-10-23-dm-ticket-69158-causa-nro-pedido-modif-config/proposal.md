**Ticket JKmate:** #69158 -- Ajuste form Generación Servicios Sociales

## Why

Grupo Plenitud necesita registrar y clasificar las modificaciones que se hacen sobre una afiliación de servicios sociales: quién la hizo, cuándo, por qué (Causa) y bajo qué número de pedido. Hoy ese dato no existe: el usuario logueado solo queda en la tabla temporal (`CONFIG_CUOTAS_PER_TEMP.COD_USUARIO_LOGUEADO`), y las tablas `HIST_*` que alimentan la pestaña "Cambios en la afiliación" de Consulta Mostrador registran cambios por fila de detalle, sin usuario ni motivo de la modificación.

## What Changes

- Nueva tabla `LOG_MODIF_CONFIGS` (una fila por modificación de afiliación: `COD_CONFIGURACION`, `FECHA_HORA`, `COD_USUARIO`, `COD_CATEGORIA_MENSAJE` → `CAT_MENSAJE`, `NRO_PEDIDO`) con secuencia, FKs, CHECKs e índice.
- Nuevos SPs + webservices: `PROC_INS_LOG_MODIF_CONFIG` (grabar) y `PROC_GET_LOG_MODIF_CONFIG` (consultar todas las modificaciones de una afiliación).
- Generación de Servicios Sociales (`111161007`), **solo `PRJ_PLENITUD`**:
  - Panel "Datos de la modificación" con **Causa*** (lista de selección con las categorías de `CAT_MENSAJE`) y **N° Pedido*** (letras, dígitos y guion, en mayúsculas, máx. 20) al inicio del contenedor de acciones (`CP1_CONTROL_FORM_11258234`), visible solo con una afiliación existente cargada.
  - Ambos campos obligatorios: se validan al inicio de Generar Certificado (`CONTROL_FORM_111121519`), Recupero (`btnRecupero`), Retiro Venta (`bRegenerarContrato`, al abrir su ventana) y Dar de baja el contrato (`dDarBajaContrato`, al abrir su ventana), antes de ejecutar nada. Generar Certificado con Renovación (`btnRenovacion`) no los exige, pero si se cargó solo uno de los dos, avisa y no renueva (ajuste del cliente, 2026-10-22).
  - Una fila de log por acción del usuario, grabada en dos puntos: `GenerarCertificado()` cuando `EDICION`, y si es renovación solo con Causa y N° Pedido cargados (cubre certificado, renovación con datos y el cierre de recupero y retiro venta, que solo tocan tablas temporales), y éxito de `PROC_BAJA_CERTIFICADO` en la baja manual. La baja abierta automáticamente desde `GenerarCertificado()` no graba otra fila. Las altas nuevas no se registran; las renovaciones, solo si se cargaron Causa y N° Pedido.
- Consulta Mostrador de Servicios Sociales (`1000010134`), **solo `PRJ_PLENITUD`**: en la sección Contactos, subpestaña "Titular actual" (`TAB_CONTACTOS_ACTUAL`), debajo de los mensajes, el panel "Modificaciones registradas" (`PANEL_MODIF_AFI`) con la grilla `GRILLA_MODIF_AFI` (Fecha-Hora | Usuario | Causa | N° Pedido), que se carga sola al entrar a Contactos con todas las modificaciones de la afiliación. La pestaña "Cambios en la afiliación" queda como antes del change.
- Para otros clientes no aparece ningún control nuevo ni cambia ningún comportamiento.
- **Cambios pedidos por el cliente (2026-10-20)**, sobre lo ya implementado: Causa pasó de texto libre a lista de `CAT_MENSAJE` (se cambia la columna `CAUSA` por `COD_CATEGORIA_MENSAJE`), y la grilla con su título se movió de la pestaña Cambios a Contactos (ver D9 de `design.md`).
- **Ajuste del cliente (2026-10-21)**: Generar Certificado con Renovación no valida ni envía Causa y N° Pedido, así que la renovación no graba fila en `LOG_MODIF_CONFIGS`. Solo cambia JS de 111161007; la base no se toca (ver D10 de `design.md`). **Reemplazado por el ajuste del 2026-10-22.**
- **Ajuste del cliente (2026-10-22)** (ver D11 de `design.md`):
  - N° Pedido pasa a ser alfanumérico: letras, dígitos y guion, guardado en mayúsculas, máx. 20 (la columna sigue `VARCHAR(20)`). Cambian el keyup de `txtNroPedidoModif`, el CHECK `CHK_LOG_MODIF_CONFIGS_PEDIDO` y `PROC_INS_LOG_MODIF_CONFIG`.
  - Renovación con registro opcional: no exige Causa ni N° Pedido; con los dos vacíos renueva sin log, con los dos cargados graba una fila, y con uno solo avisa y no renueva.

## Capabilities

### New Capabilities
- `generacion_servicios_sociales/registro-modificaciones-afiliacion`: captura obligatoria de Causa y N° de Pedido y registro en log de cada modificación de una afiliación existente (Plenitud).
- `consulta_mostrador_servicios_sociales/historial-modificaciones-afiliacion`: consulta del log de modificaciones en la sección Contactos, subpestaña "Titular actual" (Plenitud).

### Modified Capabilities
<!-- Ninguna: no cambian requisitos de specs existentes. -->

## Impact

**Formularios / código afectado**
- `JK3-ADA/Forms/111161007-generacion_servicios_sociales/`: `eventos/111161007-FORM_SCRIPTS.js` (`GenerarCertificado`, `continuarBaja`, `limpiarFormulario`, funciones nuevas de validación/grabación), `eventos/111161007-FORM_ONLOAD.js`, y los eventos click de `btnRenovacion`, `btnRecupero`, `CONTROL_FORM_111121519`, `bRegenerarContrato`, `dDarBajaContrato`.
- `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/` (ya montado): `eventos/1000010134-FORM_SCRIPTS.js` (`$("#TAB_TAB_CONTACTOS").click`, limpiado de grillas, función nueva de carga), evento `BTN_OBTENER_AFI_CLICK` (se le quita el bloque Plenitud) y el onLoad. `BTN_OBTENER_AFI_CLICK` fue modificado por el desarrollador 111748 el 2026-10-13; confirmado que no hay trabajo en curso sobre él.

**Tools MCP para el cambio estructural**
- `crear_control` (panel + controles en 111161007, incluido el SELECTDATASET `ddlCausaModif`; panel con título + grilla en 1000010134), `modificar_control`/`mover_control`/`eliminar_control` (ajustes de diseño, reemplazo de `txtCausaModif`, traslado de `PANEL_MODIF_AFI` a Contactos), `agregar_columna_grilla` (4 columnas de `GRILLA_MODIF_AFI`), `crear_webservice_desde_procedure`, `agregar_parametro_webservice`/`eliminar_parametro_webservice` (firma nueva de los 2 SPs), `linkear_webservice_formulario`, `compilar_y_previsualizar`. Los eventos existentes se editan en su `.js`.

**Base de datos** (scripts en `db-scripts/generacion_servicios_sociales/pendientes/`, se aplican con confirmación explícita vía `jkmate-apply`)
- Nuevos: tabla `LOG_MODIF_CONFIGS`, secuencia `GEN_LOG_MODIF_CONFIGS`, trigger `LOG_MODIF_CONFIGS_BI`, índice `IDX_LOG_MODIF_CONFIGS_CFG_FEC`, SPs `PROC_INS_LOG_MODIF_CONFIG` y `PROC_GET_LOG_MODIF_CONFIG`.
- No se modifica ningún objeto existente (`PROC_GUARDAR_CUOPER_DE_TEMPO`, `PROC_BAJA_CERTIFICADO`, `PROC_REGENERAR_VENTA_SS`, `JKMT_RECUPERAR_CERTIF`, `PROC_HIST_COTITULAR_PLAN_XFEC` quedan intactos), por lo que no aplica análisis `JKMT_DONDE_SE_USA`.
- Cambios del cliente (scripts `04` a `07`, con rollback previo en `db-scripts/generacion_servicios_sociales/rollback/`): se alteran `LOG_MODIF_CONFIGS` (sale `CAUSA` y su CHECK, entra `COD_CATEGORIA_MENSAJE` con FK `FK_LOG_MODIF_CONFIGS_CAT_MSJ` → `CAT_MENSAJE`), `PROC_INS_LOG_MODIF_CONFIG` (`P_CAUSA` → `P_COD_CATEGORIA_MENSAJE`) y `PROC_GET_LOG_MODIF_CONFIG` (sin parámetros de fecha). Son objetos creados por este change, sin otros consumidores que estos dos formularios, así que tampoco aplica `JKMT_DONDE_SE_USA`. `CAT_MENSAJE` solo se lee.
- Ajuste del 2026-10-22 (scripts `08` y `09`, con rollback previo): se recrea `CHK_LOG_MODIF_CONFIGS_PEDIDO` con la regla alfanumérica y se hace `CREATE OR ALTER` de `PROC_INS_LOG_MODIF_CONFIG` (mayúsculas y validación nueva; firma y webservice sin cambios). Se actualiza también `db-scripts/generacion_servicios_sociales/consolidado/dm-ticket-69158-log-modif-configs-consolidado.sql`; en una base donde ya se corrió la versión anterior del consolidado se corren `08` y `09`. Objetos de este change: no aplica `JKMT_DONDE_SE_USA`.

**Dependencias nuevas a declarar en `dependencias.json`**
- 111161007: webservice `PROC_INS_LOG_MODIF_CONFIG`.
- 1000010134: webservice `PROC_GET_LOG_MODIF_CONFIG`.

**Riesgos**
- Los SPs involucrados se verificaron contra `PLENITUD_TEST` (idénticos a DESARROLLO; `PROC_REGENERAR_VENTA_SS` solo existe en Plenitud y solo toca temporales). La regeneración no se puede probar en DESARROLLO.
- La grabación del log es una llamada aparte, posterior a la operación: si falla, la operación queda hecha sin registro (se avisa al usuario).
- El script `04` borra todas las filas de `LOG_MODIF_CONFIGS` (en DESARROLLO hay 6 de prueba, con Causa en texto libre). Supone que la tabla todavía no está desplegada en Plenitud con datos reales; si lo estuviera, hay que migrar esas filas en vez de borrarlas.
- El combo Causa muestra todas las categorías de `CAT_MENSAJE` sin filtro (igual que `ddlCatMensaje` en Contactos), incluidas las que no tienen que ver con modificaciones (decisión del desarrollador, 2026-10-20).
