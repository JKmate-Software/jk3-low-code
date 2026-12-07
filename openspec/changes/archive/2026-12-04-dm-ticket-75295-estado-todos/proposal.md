**Ticket JKmate:** #75295 -- Error en formulario Listado de comprobantes asignados

## Why

Después de la corrección del período (change `dm-ticket-75295-filtro-fechas-comp-asignados`, archivado el 2026-12-03), la cliente probó en tepic-test y pidió una opción **"Todos"** en el panel Estado para ver de una vez a todas las personas que usaron un talonario en un período. En su captura (talonario "Recibo FR Cobra1 AL", período 01/10/2026 a 03/12/2026, sin estado elegido) "no hace nada, no genera ningún Excel": hoy hay que elegir uno de los cinco estados y, sin ninguno, la exportación no corre. Si la versión nueva estaba cargada, eso debió mostrar el aviso "Seleccione el tipo de listado"; que no lo viera apunta a una versión vieja en la caché del navegador.

## What Changes

- Nuevo radio **"Todos"** (`RADIO_TODOS`, `COD_TIPO_CONTROL` 3) dentro del panel Estado (`CONTROL_FORM_100842393`), en el lugar libre al lado de "Utilizados en ventas", en el mismo grupo excluyente `RadiosForm` que los otros cinco.
- "Todos" viene **marcado al abrir el formulario** (`FORM_ONLOAD`), así nunca se exporta sin estado elegido.
- `BTNEXPORTAR_CLICK`: con "Todos" se piden en una sola llamada Asignados, Desasignados, Utilizados en ventas y Utilizados en cobros (`P_INCLUIR_ASIGNADOS`, `P_INCLUIR_DESASIGNADOS`, `P_INCLUIR_VENTAS`, `P_INCLUIR_COBRANZAS` en 1). **No incluye Pendientes** (`P_INCLUIR_SIN_ASIGNAR`): esos folios todavía no se entregaron a nadie, no tienen fecha y se filtran por asignador, así que mezclarlos rompería el sentido de "quién usó el talonario en el período".
- La validación "Seleccione el tipo de listado" pasa a contemplar también `RADIO_TODOS`.
- El SP `PROC_LIST_COMPROBANTES_ASIG_JK3` no se toca: sus cinco bloques ya se activan cada uno con su propio flag y la columna `ESTADO` distingue las filas.
- El receptor vacío ya trae a todas las personas (`COALESCE(:P_COD_RECEPTOR, ...)` en el SP) y el combo tiene la ✕ para limpiarlo: no requiere cambio, se le explica a la cliente.

**Fuera de alcance:**
- Incluir Pendientes en "Todos" o cambiar el filtro de Pendientes (sigue usando el combo Asignador).
- Columnas vacías del Excel que no corresponden a cada estado (con "Todos" se mezclan filas de cuatro estados; se distinguen por `ESTADO`).
- `R_TODOS_RECEPTOR`/`R_TODOS_ASIGNADOR` que `FORM_SCRIPTS` todavía nombra sin que existan los controles (código muerto, no rompe).
- `btnImprimir` (oculto) y el reporte viejo.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `listado_comprobantes_asignados/exportacion-comprobantes-asignados`: se agrega la opción "Todos" (cuatro estados con fecha en un solo Excel, marcada por defecto) y la validación del tipo de listado la contempla.

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100841184-listado_comprobantes_asignados/` (`abm/listado_comprobantes_asignados`). Hoy está enviado a la central (solo en `JK3-ADA/Inspect/`): hay que retomarlo con `jkmate-form-checkout` antes de tocarlo y volver a enviarlo al final.
  - Control nuevo `RADIO_TODOS` (tipo 3) hijo de `CONTROL_FORM_100842393`.
  - Eventos existentes modificados (edición completa del `.js`): `FORM_ONLOAD`, `FORM_SCRIPTS`, `BTNEXPORTAR_CLICK`.
- **Tools MCP:** `buscar_formulario_vcs`/`solicitar_formulario_vcs`/`tomar_formulario_vcs`/`enviar_formulario_vcs` (vía `jkmate-form-checkout`), `crear_control`, `compilar_y_previsualizar`.
- **Cambios de BD:** sin cambios de esquema ni de SP.
- **Dependencias a declarar en `dependencias.json`:** ninguna nueva (`PROC_LIST_COMPROBANTES_ASIG_JK3` ya quedó linkeado en el change anterior).
- **Consumidores:** no se modifica ningún SP, webservice, browser ni reporte compartido (no aplica `JKMT_DONDE_SE_USA`).
