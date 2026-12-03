**Ticket JKmate:** #75295 -- Error en formulario Listado de comprobantes asignados

## Why

En el formulario Listado de Comprobantes Asignados (Desarrollo Urbano de Tepic), el botón Exportar ignora el período elegido: con octubre 2026 y un talonario genera el Excel desde enero hasta hoy. La causa está en `PROC_LIST_COMPROBANTES_ASIG_JK3`: en los 5 bloques del `WHERE` la condición `:P_NRO_COMPROBANTE IS NULL OR X.NRO_COMPROBANTE = :P_NRO_COMPROBANTE` va sin paréntesis. Como `AND` precede a `OR`, cuando no se filtra por un comprobante puntual (el uso normal) quedan afuera el filtro de fechas y el de rango de números. Reproducido en tepic-prod: con octubre 2026 + "Asignados" devuelve 1777 filas (05/01 a 02/12) y solo 136 son de octubre. La cliente reabrió el ticket el 01/12 porque el "resuelto" del 06/11 no cambió nada (el SP es idéntico en tepic-prod y tepic-test).

Además, `btnExportar` (`BTNEXPORTAR_CLICK`) llama al webservice de forma sincrónica (`WebserviceJKMT.Ejecutar(..., false)`) y sin indicador de carga, así que la pantalla queda congelada mientras procesa (en tepic-test, "Utilizados en cobros" sin filtros son 43.707 filas). Y si el resultado viene vacío (ninguna opción de listado elegida, período sin datos, "Desde" posterior a "Hasta", comprobante inexistente), el código hace `resultados[0].RESULTADO` sobre un arreglo vacío: salta un error de JavaScript, no se genera el Excel y el usuario no ve ningún mensaje.

## What Changes

- Crear en DESARROLLO el SP `PROC_LIST_COMPROBANTES_ASIG_JK3` (hoy existe solo en las bases de Tepic; en DESARROLLO está el webservice pero no el SP), partiendo de la versión vigente en tepic-prod y agrupando entre paréntesis la condición de `P_NRO_COMPROBANTE` en los 5 bloques (Pendientes de asignar, Asignados, Desasignados, Ventas y Cobranzas). Misma firma: mismos parámetros de entrada y mismas columnas de salida.
- Agregar al SP el encabezado de comentario de la casa (Nombre / Descripción / Última modificación).
- Linkear al formulario el webservice `PROC_LIST_COMPROBANTES_ASIG_JK3` (cod 170182, ya existe en DESARROLLO), que hoy lo usa `btnExportar` pero no figura en `dependencias/dependencias.json`.
- `BTNEXPORTAR_CLICK` ya manda `P_FECHA_DESDE`/`P_FECHA_HASTA` correctamente: el filtro no requiere cambios en el JS.
- Retomar el formulario 100841184 (ya enviado a la central) para los cambios siguientes.
- Agregar el control **"Pantalla de cargando"** (`COD_TIPO_CONTROL` 38, existente en `TIPOS_CONTROLES`) con ID `spinner`.
- `BTNEXPORTAR_CLICK`:
  - llamada asincrónica (sin el `false`), con `$("#spinner").show()` antes y `.hide()` tanto en el éxito como en el error, y `btnExportar` deshabilitado mientras procesa;
  - resultado vacío → `BSAlert("No hay datos para los filtros seleccionados")`, sin generar el Excel;
  - validaciones antes de llamar, cada una con `BSAlert` y sin llamar al webservice: opción de listado elegida (`RADIO_PENDIENTES`, `RADIO_ASIGNADOS`, `RADIO_DES_ASIG`, `RADIO_VENTAS`, `RADIO_COBRANZAS`), `fecha_desde`/`fecha_hasta` válidas y `fecha_desde` no posterior a `fecha_hasta`;
  - `alert(error)` → `BSAlert(error)`;
  - el Excel deja de incluir las columnas `RESULTADO` y `MENSAJE_ERROR` (se filtran en el evento antes de `generateAsExcel`).

**Fuera de alcance:**
- Botón `btnImprimir` (oculto por `FORM_ONLOAD`, usa el reporte viejo `ReporteListadoCompAsign` / `listadoAsignComp`).
- Agregar filtro de fechas a "Pendientes de asignar" (esos comprobantes no tienen fecha propia).
- En "Pendientes de asignar" el SP filtra `A.COD_RECEPTOR` con `P_COD_RECEPTOR_ASIGNADOR`: se mantiene como está, queda a confirmar con la cliente si debería usar el receptor.
- Contrato `MENSAJE_ERROR` (hoy `VARCHAR(200)`, convención `VARCHAR(500)`): no se toca para no cambiar la firma.
- Columnas vacías del Excel que no corresponden a la opción elegida (p. ej. `CLIENTE` en "Asignados"): siguen saliendo.
- `generateAsExcel` en `FORM_SCRIPTS`: no se modifica.

## Capabilities

### New Capabilities
- `listado_comprobantes_asignados/exportacion-comprobantes-asignados`: la exportación a Excel del listado respeta todos los filtros elegidos (período, talonario, rango de números, comprobante puntual, asignador, receptor y tipo de listado), muestra un indicador de carga mientras procesa, valida los filtros antes de llamar y avisa cuando no hay datos o hay un error.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100841184-listado_comprobantes_asignados/` (`abm/listado_comprobantes_asignados`). Control nuevo `spinner` (tipo 38) y evento modificado `BTNEXPORTAR_CLICK` (edición completa del `.js` existente en `eventos/`).
- **Tools MCP:** `linkear_webservice_formulario` para asociar `PROC_LIST_COMPROBANTES_ASIG_JK3` al formulario; `crear_control` para el `spinner`; `compilar_y_previsualizar` para verificar; `buscar_formulario_vcs`/`solicitar_formulario_vcs`/`tomar_formulario_vcs`/`enviar_formulario_vcs` para retomar y volver a enviar el formulario.
- **Cambios de BD:** creación de `PROC_LIST_COMPROBANTES_ASIG_JK3` en DESARROLLO (`db-scripts/listado_comprobantes_asignados/pendientes/proc_list_comprobantes_asig_jk3.sql`). Es un `CREATE OR ALTER`: en DESARROLLO es nuevo; en Tepic, al migrar, reemplaza la versión con el error. Sin cambios de esquema de tablas.
- **Dependencias a declarar en `dependencias.json`:** webservice `PROC_LIST_COMPROBANTES_ASIG_JK3`.
- **Consumidores (`JKMT_DONDE_SE_USA` en tepic-prod, porque en DESARROLLO el SP no existe):**
  - `abm/listado_comprobantes_asignados` → `btnExportar` (`BTNEXPORTAR_CLICK`), vía el webservice `PROC_LIST_COMPROBANTES_ASIG_JK3` (riesgo MEDIO): solo cambia la lógica interna, con la misma firma. Es el único consumidor.
